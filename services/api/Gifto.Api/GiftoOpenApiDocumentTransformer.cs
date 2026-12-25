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
        // the endpoint metadata (US-GFT-05, design §3.6).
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

        return Task.CompletedTask;
    }
}
