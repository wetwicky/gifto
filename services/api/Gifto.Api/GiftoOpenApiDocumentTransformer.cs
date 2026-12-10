using Microsoft.AspNetCore.OpenApi;
using Microsoft.OpenApi;

namespace Gifto.Api;

internal sealed class GiftoOpenApiDocumentTransformer : IOpenApiDocumentTransformer
{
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

        return Task.CompletedTask;
    }
}
