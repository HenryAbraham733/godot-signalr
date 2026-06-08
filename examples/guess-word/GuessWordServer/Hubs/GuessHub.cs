using System.Collections.Concurrent;
using Microsoft.AspNetCore.SignalR;

namespace GuessWordServer.Hubs;

public class GuessHub : Hub
{
    private static readonly string[] WordList =
    {
        "godot", "signalr", "rocket", "puzzle", "dragon",
        "forest", "wizard", "planet", "shadow", "thunder",
    };

    private const int MaxWrongGuesses = 6;

    private readonly GameRegistry _registry;

    public GuessHub(GameRegistry registry) => _registry = registry;

    public GameState NewGame()
    {
        var game = _registry.NewGame(Context.ConnectionId, PickWord());
        return Snapshot(game);
    }

    public GuessResult Guess(string letterRaw)
    {
        var letter = (letterRaw ?? "").Trim().ToLowerInvariant();
        if (letter.Length != 1 || !char.IsLetter(letter[0]))
            throw new HubException("Send a single letter.");

        if (!_registry.TryGet(Context.ConnectionId, out var game))
            throw new HubException("No game in progress. Call NewGame() first.");

        if (game.Finished)
            throw new HubException("Game already finished. Call NewGame() to start a new one.");

        var ch = letter[0];
        var status = GuessStatus.Wrong;

        if (game.Guessed.Contains(ch))
        {
            status = GuessStatus.AlreadyGuessed;
        }
        else
        {
            game.Guessed.Add(ch);
            if (game.Word.Contains(ch))
            {
                status = GuessStatus.Correct;
                if (game.Word.All(c => game.Guessed.Contains(c)))
                {
                    game.Finished = true;
                    game.Won = true;
                    status = GuessStatus.Won;
                }
            }
            else
            {
                game.WrongCount++;
                if (game.WrongCount >= MaxWrongGuesses)
                {
                    game.Finished = true;
                    status = GuessStatus.Lost;
                }
            }
        }

        return new GuessResult
        {
            Status = status.ToString(),
            State = Snapshot(game),
        };
    }

    public override Task OnDisconnectedAsync(Exception? exception)
    {
        _registry.Remove(Context.ConnectionId);
        return base.OnDisconnectedAsync(exception);
    }

    private static string PickWord()
        => WordList[Random.Shared.Next(WordList.Length)];

    private static GameState Snapshot(Game g) => new()
    {
        Mask = string.Concat(g.Word.Select(c => g.Guessed.Contains(c) ? c : '_')),
        Guessed = g.Guessed.OrderBy(c => c).ToArray(),
        WrongCount = g.WrongCount,
        WrongAllowed = MaxWrongGuesses,
        Finished = g.Finished,
        Won = g.Won,
        Reveal = g.Finished ? g.Word : null,
    };
}

public enum GuessStatus { Correct, Wrong, AlreadyGuessed, Won, Lost }

public class GuessResult
{
    public string Status { get; set; } = "";
    public GameState State { get; set; } = new();
}

public class GameState
{
    public string Mask { get; set; } = "";
    public char[] Guessed { get; set; } = Array.Empty<char>();
    public int WrongCount { get; set; }
    public int WrongAllowed { get; set; }
    public bool Finished { get; set; }
    public bool Won { get; set; }
    public string? Reveal { get; set; }
}

public class Game
{
    public string Word { get; init; } = "";
    public HashSet<char> Guessed { get; } = new();
    public int WrongCount { get; set; }
    public bool Finished { get; set; }
    public bool Won { get; set; }
}

public class GameRegistry
{
    private readonly ConcurrentDictionary<string, Game> _games = new();

    public Game NewGame(string connectionId, string word)
    {
        var g = new Game { Word = word };
        _games[connectionId] = g;
        return g;
    }

    public bool TryGet(string connectionId, out Game game)
        => _games.TryGetValue(connectionId, out game!);

    public void Remove(string connectionId) => _games.TryRemove(connectionId, out _);
}
