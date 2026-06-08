using System.Collections.Concurrent;
using Microsoft.AspNetCore.SignalR;

namespace ChatRoomServer.Hubs;

public class ChatHub : Hub
{
    // ConnectionId -> Username
    private static readonly ConcurrentDictionary<string, string> Users = new();

    // Last 50 messages, broadcast to newcomers on Join
    private static readonly LinkedList<ChatMessage> History = new();
    private const int HistoryLimit = 50;
    private static readonly object HistoryLock = new();

    public async Task<bool> Join(string username)
    {
        username = (username ?? string.Empty).Trim();
        if (string.IsNullOrWhiteSpace(username) || username.Length > 24)
            return false;

        if (Users.Values.Any(u => string.Equals(u, username, StringComparison.OrdinalIgnoreCase)))
            return false;

        Users[Context.ConnectionId] = username;
        await Clients.Others.SendAsync("UserJoined", username);
        return true;
    }

    public Task<List<ChatMessage>> GetHistory()
    {
        lock (HistoryLock)
        {
            return Task.FromResult(History.ToList());
        }
    }

    public async Task SendMessage(string text)
    {
        if (!Users.TryGetValue(Context.ConnectionId, out var user))
            throw new HubException("Call Join(username) first.");

        text = (text ?? string.Empty).Trim();
        if (text.Length == 0) return;
        if (text.Length > 500) text = text[..500];

        var msg = new ChatMessage
        {
            User = user,
            Text = text,
            SentAtUnixMs = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
        };

        lock (HistoryLock)
        {
            History.AddLast(msg);
            while (History.Count > HistoryLimit) History.RemoveFirst();
        }

        await Clients.All.SendAsync("ReceiveMessage", msg.User, msg.Text, msg.SentAtUnixMs);
    }

    public override Task OnDisconnectedAsync(Exception? exception)
    {
        if (Users.TryRemove(Context.ConnectionId, out var user))
        {
            Clients.Others.SendAsync("UserLeft", user);
        }
        return base.OnDisconnectedAsync(exception);
    }
}

public class ChatMessage
{
    public string User { get; set; } = "";
    public string Text { get; set; } = "";
    public long SentAtUnixMs { get; set; }
}
