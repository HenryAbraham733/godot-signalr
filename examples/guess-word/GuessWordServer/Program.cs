using GuessWordServer.Hubs;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSignalR();
builder.Services.AddSingleton<GameRegistry>();

builder.Services.AddCors(options =>
{
    options.AddDefaultPolicy(p => p
        .AllowAnyHeader()
        .AllowAnyMethod()
        .SetIsOriginAllowed(_ => true)
        .AllowCredentials());
});

var app = builder.Build();
app.UseCors();
app.MapHub<GuessHub>("/guessHub");

app.MapGet("/", () => "Guess-word SignalR server is running. Hub: /guessHub");

app.Run();
