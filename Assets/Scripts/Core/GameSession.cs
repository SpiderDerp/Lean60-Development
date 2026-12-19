public static class GameSession
{
    public enum Difficulty
    {
        Normal,
        Hard
    }

    public static Difficulty Selected { get; set; } = Difficulty.Normal;
    public static bool HasChosen { get; set; }
    public static int RunSeed { get; set; }
    public static bool LastWin { get; set; }
    public static int LastDeaths { get; set; }
    public static float LastRunSeconds { get; set; }
}
