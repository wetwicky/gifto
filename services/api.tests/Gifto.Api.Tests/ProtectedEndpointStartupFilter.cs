using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;

namespace Gifto.Api.Tests;

internal sealed class ProtectedEndpointStartupFilter : IStartupFilter
{
    public Action<IApplicationBuilder> Configure(Action<IApplicationBuilder> next)
    {
        return app =>
        {
            app.UseWhen(
                static context => context.Request.Path == "/__test/protected",
                branch =>
                {
                    branch.UseRouting();
                    branch.UseAuthentication();
                    branch.UseAuthorization();
                    branch.UseEndpoints(endpoints =>
                    {
                        endpoints.MapGet("/__test/protected", () => Results.Ok());
                    });
                });

            next(app);
        };
    }
}
