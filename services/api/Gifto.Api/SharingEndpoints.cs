using System.Security.Claims;
using Gifto.Domain;
using Gifto.Infrastructure.Cosmos;

namespace Gifto.Api;

internal static class SharingEndpoints
{
    public static void MapSharing(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/connections", GetConnectionsAsync)
            .WithName("getConnections").WithTags("lists")
            .WithDescription("My active connections with stable ids, display names and versions.")
            .Produces<ConnectionCollection>(200).Produces(401).Produces(403);
        endpoints.MapDelete("/v1/connections/{connectionId}", RemoveConnectionAsync)
            .WithName("removeConnection").WithTags("lists")
            .WithDescription("Remove my connection without cancelling reservations.")
            .Produces(204).Produces(401).Produces(403).Produces(404);
        endpoints.MapGet("/v1/shared-lists", GetSharedAsync)
            .WithName("getSharedLists").WithTags("lists")
            .WithDescription("Active wishlists explicitly shared with me by my connections.")
            .Produces<SharedListCollection>(200).Produces(401).Produces(403);
        endpoints.MapGet("/v1/lists/{listId}/sharing", GetSharingAsync)
            .WithName("getListSharing").WithTags("lists")
            .WithDescription("Connections and grants for a wishlist I own.")
            .Produces<ListSharing>(200).Produces(401).Produces(403).Produces(404).Produces(412);
        endpoints.MapPut("/v1/lists/{listId}/sharing/{connectionId}", ShareAsync)
            .WithName("shareList").WithTags("lists")
            .WithDescription("Grant access to one of my active connections. Send the list etag in If-Match.")
            .Produces(204).Produces(401).Produces(403).Produces(404).Produces(409).Produces(412).Produces(428);
        endpoints.MapDelete("/v1/lists/{listId}/sharing/{connectionId}", UnshareAsync)
            .WithName("unshareList").WithTags("lists")
            .WithDescription("Revoke a grant on a wishlist I own, even if the connection is no longer active. Send the list etag in If-Match.")
            .Produces(204).Produces(401).Produces(403).Produces(404).Produces(412).Produces(428);
    }

    private static async Task<IResult> RemoveConnectionAsync(
        string connectionId, string version, HttpContext context, ClaimsPrincipal user, IUserStore users,
        RelationshipService relationships, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null) return refusal;
        if (string.IsNullOrWhiteSpace(connectionId) || string.IsNullOrWhiteSpace(version) || version.Length > 64)
            return Results.NotFound();
        return await relationships.RemoveAsync(id!, email!, connectionId, version, ct)
            ? Results.NoContent()
            : Results.NotFound();
    }

    private static async Task<IResult> GetConnectionsAsync(
        HttpContext context, ClaimsPrincipal user, IUserStore users, ListSharingService sharing, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        return refusal ?? Results.Ok(new ConnectionCollection(await sharing.ConnectionsAsync(id!, email!, ct)));
    }

    private static async Task<IResult> GetSharedAsync(
        HttpContext context, ClaimsPrincipal user, IUserStore users, IListStore lists, ListSharingService sharing, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }

        var connections = await sharing.ConnectionsAsync(id!, email!, ct);
        var items = new List<SharedListSummary>();
        foreach (var candidate in await lists.ListActiveGrantedToAsync(id!, ct))
        {
            var stored = await sharing.ReadableAsync(candidate.List.Id, id!, connections, ct);
            if (stored is not null && stored.List.OwnerId != id)
            {
                var owner = connections.FirstOrDefault(c => c.Id == stored.List.OwnerId);
                if (owner is not null && await sharing.FenceAsync(stored, ct))
                {
                    var list = stored.List;
                    items.Add(new SharedListSummary(list.Id, list.Name, list.CreatedAt, list.UpdatedAt, ETag(list),
                        string.IsNullOrWhiteSpace(owner.DisplayName) ? null : owner.DisplayName));
                }
            }
        }

        return Results.Ok(new SharedListCollection(items.OrderBy(l => l.CreatedAt).ThenBy(l => l.Id, StringComparer.Ordinal).ToList()));
    }

    private static async Task<IResult> GetSharingAsync(
        string listId, HttpContext context, ClaimsPrincipal user, IUserStore users,
        IListStore lists, ListSharingService sharing, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }

        var stored = await OwnedAsync(listId, id!, lists, ct);
        if (stored is null)
        {
            return Results.NotFound();
        }

        var connections = await sharing.ConnectionsAsync(id!, email!, ct);
        // Preserve a revocation path for grants whose profiles/connections disappeared.
        // Do not look up those profiles or reveal any new identity information.
        var items = connections.Select(c => new SharingConnection(c.Id, c.DisplayName, ListSharingService.HasGrant(stored.List, c.Id, c.Version))).ToList();
        items.AddRange(stored.List.Grants.Except(connections.Select(c => c.Id), StringComparer.Ordinal)
            .Select(grant => new SharingConnection(grant, null, true)));
        if (!await sharing.FenceAsync(stored, ct))
        {
            return Results.StatusCode(412);
        }

        var etag = ETag(stored.List);
        context.Response.Headers.ETag = etag;
        return Results.Ok(new ListSharing(etag, items));
    }

    private static Task<IResult> ShareAsync(
        string listId, string connectionId, HttpContext context, ClaimsPrincipal user, IUserStore users,
        IListStore lists, ListSharingService sharing, TimeProvider time, CancellationToken ct) =>
        ChangeAsync(listId, connectionId, true, context, user, users, lists, sharing, time, ct);

    private static Task<IResult> UnshareAsync(
        string listId, string connectionId, HttpContext context, ClaimsPrincipal user, IUserStore users,
        IListStore lists, ListSharingService sharing, TimeProvider time, CancellationToken ct) =>
        ChangeAsync(listId, connectionId, false, context, user, users, lists, sharing, time, ct);

    private static async Task<IResult> ChangeAsync(
        string listId, string connectionId, bool share, HttpContext context, ClaimsPrincipal user, IUserStore users,
        IListStore lists, ListSharingService sharing, TimeProvider time, CancellationToken ct)
    {
        context.Response.Headers.CacheControl = "no-store";
        var (id, email, refusal) = await InvitationEndpoints.CallerAsync(user, users, ct);
        if (refusal is not null)
        {
            return refusal;
        }

        var stored = await OwnedAsync(listId, id!, lists, ct);
        if (stored is null)
        {
            return Results.NotFound();
        }

        var ifMatch = context.Request.Headers.IfMatch.ToString().Trim();
        if (ifMatch.Length == 0)
        {
            return Results.StatusCode(428);
        }

        if (ifMatch != ETag(stored.List))
        {
            return Results.StatusCode(412);
        }

        Connection? connection = null;
        if (share)
        {
            var connections = await sharing.ConnectionsAsync(id!, email!, ct);
            connection = connections.FirstOrDefault(c => c.Id == connectionId);
            if (ListAccessPolicy.Share(ListSharingService.Snapshot(stored.List), new UserId(id!),
                connection is not null) != ShareDecision.Allowed)
            {
                return Results.Problem(statusCode: 409, extensions: new Dictionary<string, object?> { ["code"] = "not_a_connection" });
            }
        }
        else if (ListAccessPolicy.Unshare(ListSharingService.Snapshot(stored.List), new UserId(id!)) != AccessDecision.Allowed)
        {
            return Results.NotFound();
        }

        var grants = stored.List.Grants.ToHashSet(StringComparer.Ordinal);
        var versions = stored.List.GrantVersions?.ToDictionary(kv => kv.Key, kv => kv.Value, StringComparer.Ordinal)
            ?? new Dictionary<string, string>(StringComparer.Ordinal);
        var changed = share
            ? grants.Add(connectionId) | !ListSharingService.HasGrant(stored.List, connectionId, connection!.Version)
            : grants.Remove(connectionId);
        if (share) versions[connectionId] = connection!.Version;
        else versions.Remove(connectionId);
        var updated = changed ? stored.List with
        {
            Grants = grants.Order(StringComparer.Ordinal).ToList(),
            GrantVersions = versions,
            UpdatedAt = time.GetUtcNow() > stored.List.UpdatedAt ? time.GetUtcNow() : stored.List.UpdatedAt.AddTicks(1),
        } : stored.List;
        // Even duplicate operations validate the Cosmos ETag; never return stale success.
        var outcome = await lists.TryReplaceAsync(updated, stored.ETag, ct);
        if (outcome.NotFound)
        {
            return Results.NotFound();
        }

        if (outcome.List is null)
        {
            return Results.StatusCode(412);
        }

        context.Response.Headers.ETag = ETag(updated);
        return Results.NoContent();
    }

    private static async Task<StoredList?> OwnedAsync(string listId, string id, IListStore lists, CancellationToken ct)
    {
        if (!Guid.TryParse(listId, out var parsed))
        {
            return null;
        }

        var stored = await lists.FindAsync(parsed.ToString("D"), ct);
        return stored is not null && stored.List.Type == "list" &&
            ListAccessPolicy.Write(ListSharingService.Snapshot(stored.List), new UserId(id)) == AccessDecision.Allowed ? stored : null;
    }

    private static string ETag(ListDocument list) => ListETag.For(list.Id, list.Name, list.UpdatedAt);
}

internal sealed record SharedListSummary(
    string Id, string Name, DateTimeOffset CreatedAt, DateTimeOffset UpdatedAt, string Etag, string? OwnerDisplayName);
internal sealed record SharedListCollection(IReadOnlyList<SharedListSummary> Items);
