using UnityEngine;

public static class Lean60Audio
{
    static bool _muted = true;

    public static bool Muted => _muted;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
    static void Init()
    {
        _muted = true;
        Apply();
    }

    public static void SetMuted(bool muted)
    {
        _muted = muted;
        Apply();
    }

    public static void Toggle()
    {
        SetMuted(!_muted);
    }

    public static void Apply()
    {
        AudioListener.volume = _muted ? 0f : 1f;
    }
}
