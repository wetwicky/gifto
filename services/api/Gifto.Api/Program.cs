using Gifto.Api;
using Gifto.Infrastructure.Cosmos;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

var builder = WebApplication.CreateBuilder(args);

var auth = builder.Configuration.GetSection(AuthOptions.SectionName).Get<AuthOptions>() ?? new AuthOptions();
var emulatorHost = builder.Configuration["FIREBASE_AUTH_EMULATOR_HOST"];

if (!string.IsNullOrWhiteSpace(emulatorHost) && !builder.Environment.IsDevelopment())
{
    throw new InvalidOperationException(
        "FIREBASE_AUTH_EMULATOR_HOST is set, but unsigned Firebase tokens are refused outside Development.");
}

builder.Services
    .AddOptions<AuthOptions>()
    .Bind(builder.Configuration.GetSection(AuthOptions.SectionName))
    .Validate(static options => !string.IsNullOrWhiteSpace(options.Issuer), "Auth:Issuer is required.")
    .Validate(static options => !string.IsNullOrWhiteSpace(options.Audience), "Auth:Audience is required.")
    .Validate(static options => !string.IsNullOrWhiteSpace(options.ProjectId), "Auth:ProjectId is required.")
    .ValidateOnStart();

var skipSignatureValidation = builder.Environment.IsDevelopment()
    && !string.IsNullOrWhiteSpace(emulatorHost)
    && auth.ProjectId.StartsWith("demo-", StringComparison.Ordinal);

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.MapInboundClaims = false;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = auth.Issuer,
            ValidateAudience = true,
            ValidAudience = auth.Audience,
            ValidateLifetime = true,
            RequireSignedTokens = !skipSignatureValidation,
        };

        if (skipSignatureValidation)
        {
            options.TokenValidationParameters.SignatureValidator = (token, _) => new JsonWebToken(token);
        }
        else
        {
            options.Authority = auth.Issuer;
            options.TokenValidationParameters.ValidAlgorithms = [SecurityAlgorithms.RsaSha256];
        }
    });

builder.Services.AddAuthorization(options =>
{
    options.FallbackPolicy = new AuthorizationPolicyBuilder()
        .RequireAuthenticatedUser()
        .Build();
});

builder.Services.AddSingleton(_ => LegalVersions.LoadEmbedded());
builder.Services.AddHostedService<LegalVersionsStartupCheck>();
builder.Services.AddProblemDetails();

// Architecture §9.1: CORS is limited to the web origin.
var webOrigins = builder.Configuration.GetSection("Cors:WebOrigins").Get<string[]>() ?? [];
builder.Services.AddCors(options => options.AddDefaultPolicy(policy => policy
    .WithOrigins(webOrigins)
    .WithMethods("GET", "POST", "PUT", "PATCH", "DELETE")
    .WithHeaders("Authorization", "Content-Type", "If-Match", "If-None-Match")));
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddSingleton<IUserStore>(_ => new CosmosUserStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<IListStore>(_ => new CosmosListStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<IWishStore>(sp =>
{
    var logger = sp.GetRequiredService<ILogger<CosmosWishStore>>();
    return new CosmosWishStore(
        builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions(),
        (listId, wishId, ex) => logger.LogError(
            ex,
            "Failed to delete orphan reservation for wish {WishId} in list {ListId}.",
            wishId,
            listId));
});

builder.Services.AddSingleton<IListDeletionService, ListDeletionService>();
builder.Services.AddSingleton<IReservationStore>(_ => new CosmosReservationStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<ISharedPurchaseStore>(_ => new CosmosSharedPurchaseStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<IReportStore>(_ => new CosmosReportStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<IRelationshipStore>(_ => new CosmosRelationshipStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<IEventStore>(_ => new CosmosEventStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<IEventPollStore>(_ => new CosmosEventPollStore(
    builder.Configuration.GetSection(CosmosOptions.SectionName).Get<CosmosOptions>() ?? new CosmosOptions()));
builder.Services.AddSingleton<RelationshipService>();
builder.Services.AddSingleton<ListSharingService>();

builder.Services.AddHealthChecks();
builder.Services.AddOpenApi(options =>
{
    options.AddDocumentTransformer<GiftoOpenApiDocumentTransformer>();
});

var app = builder.Build();

app.UseCors();
app.UseAuthentication();
app.UseAuthorization();

app.MapHealthChecks("/health").AllowAnonymous();
app.MapOnboarding();
app.MapMe();
app.MapExport();
app.MapLists();
app.MapWishes();
app.MapInvitations();
app.MapSharing();
app.MapReservations();
app.MapSharedPurchases();
app.MapReports();
app.MapEvents();
app.MapEventPolls();

app.Run();

public partial class Program;
