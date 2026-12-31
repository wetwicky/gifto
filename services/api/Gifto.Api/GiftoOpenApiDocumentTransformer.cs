using Microsoft.AspNetCore.OpenApi;
using Microsoft.OpenApi;

namespace Gifto.Api;

internal sealed class GiftoOpenApiDocumentTransformer : IOpenApiDocumentTransformer
{
    private static OpenApiResponse WithETag(IOpenApiResponse response, string description) => new()
    {
        Description = response.Description,
        Content = response.Content,
        Headers = new Dictionary<string, IOpenApiHeader>
        {
            ["ETag"] = new OpenApiHeader
            {
                Description = description,
                Schema = new OpenApiSchema { Type = JsonSchemaType.String },
            },
        },
    };

    private static OpenApiHeader StringHeader(string description) => new()
    {
        Description = description,
        Schema = new OpenApiSchema { Type = JsonSchemaType.String },
    };

    public Task TransformAsync(
        OpenApiDocument document,
        OpenApiDocumentTransformerContext context,
        CancellationToken cancellationToken)
    {
        document.Info = new OpenApiInfo
        {
            Title = "gifto API",
            Version = "0.1.0",
            Description = "gifto HTTP API.",
        };

        document.Servers?.Clear();
        document.Tags = new HashSet<OpenApiTag>
        {
            new() { Name = "health", Description = "Liveness" },
            new() { Name = "onboarding", Description = "Profile creation after sign-up" },
            new() { Name = "profile", Description = "Profile of the signed-in person" },
            new() { Name = "lists", Description = "Wishlists of the signed-in person" },
            new() { Name = "invitations", Description = "Connection invitations" },
            new() { Name = "reports", Description = "Abuse reports" },
            new() { Name = "events", Description = "Gift events" },
            new() { Name = "purchases", Description = "Shared purchases" },
        };

        document.Components ??= new OpenApiComponents();
        document.Components.SecuritySchemes ??= new Dictionary<string, IOpenApiSecurityScheme>();
        document.Components.SecuritySchemes["bearerAuth"] = new OpenApiSecurityScheme
        {
            Type = SecuritySchemeType.Http,
            Scheme = "bearer",
            BearerFormat = "JWT",
        };

        document.Security ??= [];
        document.Security.Clear();
        document.Security.Add(new OpenApiSecurityRequirement
        {
            [new OpenApiSecuritySchemeReference("bearerAuth", document)] = [],
        });

        document.Paths ??= new OpenApiPaths();
        var health = new OpenApiPathItem();
        health.AddOperation(
            HttpMethod.Get,
            new OpenApiOperation
            {
                OperationId = "getHealth",
                Description = "Liveness.",
                Tags = new HashSet<OpenApiTagReference> { new("health") },
                Security = [],
                Responses = new OpenApiResponses
                {
                    ["200"] = new OpenApiResponse
                    {
                        Description = "Liveness",
                    },
                },
            });
        document.Paths["/health"] = health;

        // The ETag of the profile and the If-Match header are not described by
        // the endpoint metadata.
        if (document.Paths.TryGetValue("/v1/me", out var me))
        {
            var getOk = me.Operations![HttpMethod.Get].Responses!["200"]!;
            me.Operations[HttpMethod.Get].Responses!["200"] = WithETag(getOk, "Version of the profile, to send back in If-Match.");
            var patch = me.Operations[HttpMethod.Patch];
            patch.Responses!["200"] = WithETag(patch.Responses["200"]!, "New version of the profile.");
            patch.Parameters =
            [
                new OpenApiParameter
                {
                    Name = "If-Match",
                    In = ParameterLocation.Header,
                    Required = true,
                    Description = "The ETag returned by the last GET or PATCH /v1/me.",
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
            ];
        }

        if (document.Paths.TryGetValue("/v1/me/currency", out var currency))
        {
            var put = currency.Operations![HttpMethod.Put];
            put.Responses!["200"] = WithETag(put.Responses["200"]!, "New version of the profile.");
            put.Parameters =
            [
                new OpenApiParameter
                {
                    Name = "If-Match",
                    In = ParameterLocation.Header,
                    Required = true,
                    Description = "The ETag returned by the last GET or update of the profile.",
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
            ];
        }

        // Response headers and the path and If-Match parameters of the list
        // routes are not described by the endpoint metadata.
        if (document.Paths.TryGetValue("/v1/lists", out var lists))
        {
            var created = lists.Operations![HttpMethod.Post].Responses!["201"]!;
            lists.Operations![HttpMethod.Post].Responses!["201"] = new OpenApiResponse
            {
                Description = created.Description,
                Content = created.Content,
                Headers = new Dictionary<string, IOpenApiHeader>
                {
                    ["Location"] = StringHeader("Path of the created list."),
                    ["ETag"] = StringHeader("Version of the list, to send back in If-Match."),
                },
            };
        }

        if (document.Paths.TryGetValue("/v1/lists/{listId}", out var list))
        {
            if (list.Operations!.TryGetValue(HttpMethod.Get, out var get))
            {
                get.Responses!["200"] = WithETag(get.Responses["200"]!, "Version of the list as its owner sees it, wishes included.");
                get.Parameters =
                [
                    new OpenApiParameter
                    {
                        Name = "listId",
                        In = ParameterLocation.Path,
                        Required = true,
                        Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                    },
                ];
            }

            var patch = list.Operations![HttpMethod.Patch];
            patch.Responses!["200"] = WithETag(patch.Responses["200"]!, "New version of the list.");
            patch.Parameters =
            [
                new OpenApiParameter
                {
                    Name = "listId",
                    In = ParameterLocation.Path,
                    Required = true,
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
                new OpenApiParameter
                {
                    Name = "If-Match",
                    In = ParameterLocation.Header,
                    Required = true,
                    Description = "The etag of the list returned by the last GET /v1/lists, POST or PATCH.",
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
            ];

            if (list.Operations!.TryGetValue(HttpMethod.Delete, out var deleteList))
            {
                deleteList.Parameters =
                [
                    new OpenApiParameter
                    {
                        Name = "listId",
                        In = ParameterLocation.Path,
                        Required = true,
                        Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                    },
                    new OpenApiParameter
                    {
                        Name = "If-Match",
                        In = ParameterLocation.Header,
                        Required = false,
                        Description = "Optional. The etag of the list; if sent and stale, nothing is deleted.",
                        Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                    },
                ];
            }
        }

        // Response headers and path / If-Match parameters of the wish routes.
        if (document.Paths.TryGetValue("/v1/lists/{listId}/wishes", out var wishes))
        {
            var post = wishes.Operations![HttpMethod.Post];
            var created = post.Responses!["201"]!;
            post.Responses!["201"] = new OpenApiResponse
            {
                Description = created.Description,
                Content = created.Content,
                Headers = new Dictionary<string, IOpenApiHeader>
                {
                    ["Location"] = StringHeader("Path of the created wish."),
                    ["ETag"] = StringHeader("Version of the wish, to send back in If-Match."),
                },
            };
            post.Parameters =
            [
                new OpenApiParameter
                {
                    Name = "listId",
                    In = ParameterLocation.Path,
                    Required = true,
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
            ];
        }

        if (document.Paths.TryGetValue("/v1/lists/{listId}/wishes/{wishId}", out var wish))
        {
            var patch = wish.Operations![HttpMethod.Patch];
            patch.Responses!["200"] = WithETag(patch.Responses["200"]!, "New version of the wish.");
            patch.Parameters =
            [
                new OpenApiParameter
                {
                    Name = "listId",
                    In = ParameterLocation.Path,
                    Required = true,
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
                new OpenApiParameter
                {
                    Name = "wishId",
                    In = ParameterLocation.Path,
                    Required = true,
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
                new OpenApiParameter
                {
                    Name = "If-Match",
                    In = ParameterLocation.Header,
                    Required = true,
                    Description = "The etag of the wish returned by the last read, POST or PATCH.",
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
            ];

            var del = wish.Operations![HttpMethod.Delete];
            del.Parameters =
            [
                new OpenApiParameter
                {
                    Name = "listId",
                    In = ParameterLocation.Path,
                    Required = true,
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
                new OpenApiParameter
                {
                    Name = "wishId",
                    In = ParameterLocation.Path,
                    Required = true,
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
                new OpenApiParameter
                {
                    Name = "If-Match",
                    In = ParameterLocation.Header,
                    Required = false,
                    Description = "Optional. The etag of the wish; if sent and stale, nothing is deleted.",
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                },
            ];
        }

        if (document.Paths.TryGetValue("/v1/lists/{listId}/sharing", out var sharing))
        {
            var get = sharing.Operations![HttpMethod.Get];
            get.Responses!["200"] = WithETag(get.Responses["200"]!, "Version of the list, to send back in If-Match.");
        }

        if (document.Paths.TryGetValue("/v1/lists/{listId}/sharing/{connectionId}", out var grant))
        {
            foreach (var operation in grant.Operations!.Values)
            {
                operation.Responses!["204"] = WithETag(operation.Responses["204"]!, "Version of the list after the grant change.");
                operation.Parameters!.Add(new OpenApiParameter
                {
                    Name = "If-Match",
                    In = ParameterLocation.Header,
                    Required = true,
                    Description = "The etag returned by the last read of the list or its sharing settings.",
                    Schema = new OpenApiSchema { Type = JsonSchemaType.String },
                });
            }
        }

        return Task.CompletedTask;
    }
}
