using ChatRoomServer.Hubs;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSignalR();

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
app.MapHub<ChatHub>("/chatHub");

app.MapGet("/", () => "Chat-room SignalR server is running. Hub: /chatHub");

app.Run();
