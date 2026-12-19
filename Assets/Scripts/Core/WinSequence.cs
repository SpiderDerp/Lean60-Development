using System.Collections;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

public class WinSequence : MonoBehaviour
{
    Image _flash;
    Image _overlay;
    CanvasGroup _headingGroup;
    CanvasGroup _titleGroup;
    CanvasGroup _statsGroup;
    RectTransform _headingRt;
    RectTransform _titleRt;
    RectTransform _statsRt;
    Text _heading;
    Text _title;
    Text _stats;
    bool _running;

    public static void Play(Transform hudRoot, string difficultyLabel, int deaths, float runSeconds)
    {
        if (hudRoot == null)
            return;

        var existing = hudRoot.GetComponentInChildren<WinSequence>(true);
        if (existing != null)
        {
            existing.Begin(difficultyLabel, deaths, runSeconds);
            return;
        }

        var go = new GameObject("WinSequence");
        go.transform.SetParent(hudRoot, false);
        go.transform.SetAsLastSibling();
        var seq = go.AddComponent<WinSequence>();
        seq.Build();
        seq.Begin(difficultyLabel, deaths, runSeconds);
    }

    void Build()
    {
        var rootRt = gameObject.AddComponent<RectTransform>();
        rootRt.anchorMin = Vector2.zero;
        rootRt.anchorMax = Vector2.one;
        rootRt.offsetMin = Vector2.zero;
        rootRt.offsetMax = Vector2.zero;

        _flash = CreateFullScreenImage("Flash", new Color(1f, 1f, 1f, 0f));
        _overlay = CreateFullScreenImage("Overlay", new Color(0f, 0f, 0f, 0f));

        var card = new GameObject("Card");
        card.transform.SetParent(transform, false);
        var cardRt = card.AddComponent<RectTransform>();
        cardRt.anchorMin = new Vector2(0.5f, 0.5f);
        cardRt.anchorMax = new Vector2(0.5f, 0.5f);
        cardRt.pivot = new Vector2(0.5f, 0.5f);
        cardRt.anchoredPosition = Vector2.zero;
        cardRt.sizeDelta = new Vector2(520f, 180f);

        _heading = CreateCardLine(card.transform, "Heading", "run complete", 14,
            new Color(1f, 1f, 1f, 0.7f), 28f, out _headingGroup, out _headingRt);
        _title = CreateCardLine(card.transform, "Title", "lean found", 42,
            Color.white, -8f, out _titleGroup, out _titleRt);
        _stats = CreateCardLine(card.transform, "Stats", string.Empty, 16,
            new Color(1f, 1f, 1f, 0.75f), -52f, out _statsGroup, out _statsRt);

        _headingGroup.alpha = 0f;
        _titleGroup.alpha = 0f;
        _statsGroup.alpha = 0f;
    }

    void Begin(string difficultyLabel, int deaths, float runSeconds)
    {
        if (_running)
            return;

        _stats.text = FormatStats(difficultyLabel, deaths, runSeconds);
        _running = true;
        gameObject.SetActive(true);
        StartCoroutine(Run());
    }

    IEnumerator Run()
    {
        // White flash
        yield return FadeImage(_flash, 0f, 0.85f, 0.08f);
        yield return FadeImage(_flash, 0.85f, 0f, 0.28f);

        // Dim overlay so the visualizer still shows through
        yield return FadeImage(_overlay, 0f, 0.55f, 0.45f);

        // Staggered card lines
        yield return RevealLine(_headingGroup, _headingRt, 0.18f);
        yield return new WaitForSecondsRealtime(0.12f);
        yield return RevealLine(_titleGroup, _titleRt, 0.28f);
        yield return new WaitForSecondsRealtime(0.12f);
        yield return RevealLine(_statsGroup, _statsRt, 0.22f);

        yield return new WaitForSecondsRealtime(3f);

        // Fade to black and drop music
        float startMusic = 1f;
        if (MusicDirector.Instance != null && MusicDirector.Instance.Source != null)
            startMusic = MusicDirector.Instance.Source.volume;

        float t = 0f;
        const float outDuration = 1.1f;
        Color overlayColor = _overlay.color;
        while (t < outDuration)
        {
            t += Time.unscaledDeltaTime;
            float u = Mathf.Clamp01(t / outDuration);
            overlayColor.a = Mathf.Lerp(0.55f, 1f, u);
            _overlay.color = overlayColor;

            if (MusicDirector.Instance != null && MusicDirector.Instance.Source != null)
                MusicDirector.Instance.Source.volume = Mathf.Lerp(startMusic, 0f, u);

            yield return null;
        }

        overlayColor.a = 1f;
        _overlay.color = overlayColor;
        if (MusicDirector.Instance != null && MusicDirector.Instance.Source != null)
        {
            MusicDirector.Instance.Source.Stop();
            MusicDirector.Instance.Source.volume = 0f;
        }

        Time.timeScale = 1f;
        SceneManager.LoadScene("Title");
    }

    IEnumerator RevealLine(CanvasGroup group, RectTransform rt, float duration)
    {
        if (group == null || rt == null)
            yield break;

        Vector2 end = rt.anchoredPosition;
        Vector2 start = end + new Vector2(0f, -14f);
        float t = 0f;
        while (t < duration)
        {
            t += Time.unscaledDeltaTime;
            float u = Mathf.Clamp01(t / duration);
            float eased = 1f - (1f - u) * (1f - u);
            group.alpha = eased;
            rt.anchoredPosition = Vector2.Lerp(start, end, eased);
            yield return null;
        }

        group.alpha = 1f;
        rt.anchoredPosition = end;
    }

    IEnumerator FadeImage(Image image, float from, float to, float duration)
    {
        if (image == null)
            yield break;

        var color = image.color;
        color.a = from;
        image.color = color;
        float t = 0f;
        while (t < duration)
        {
            t += Time.unscaledDeltaTime;
            color.a = Mathf.Lerp(from, to, Mathf.Clamp01(t / duration));
            image.color = color;
            yield return null;
        }

        color.a = to;
        image.color = color;
    }

    Image CreateFullScreenImage(string name, Color color)
    {
        var go = new GameObject(name);
        go.transform.SetParent(transform, false);
        var image = go.AddComponent<Image>();
        image.color = color;
        image.raycastTarget = false;
        var rt = image.rectTransform;
        rt.anchorMin = Vector2.zero;
        rt.anchorMax = Vector2.one;
        rt.offsetMin = Vector2.zero;
        rt.offsetMax = Vector2.zero;
        return image;
    }

    static Text CreateCardLine(Transform parent, string name, string value, int fontSize, Color color,
        float y, out CanvasGroup group, out RectTransform rt)
    {
        var go = new GameObject(name);
        go.transform.SetParent(parent, false);
        group = go.AddComponent<CanvasGroup>();
        group.blocksRaycasts = false;
        group.interactable = false;

        var text = go.AddComponent<Text>();
        text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
        if (text.font == null)
            text.font = Font.CreateDynamicFontFromOSFont("Arial", fontSize);
        text.fontSize = fontSize;
        text.alignment = TextAnchor.MiddleCenter;
        text.color = color;
        text.text = value;
        text.raycastTarget = false;

        rt = text.rectTransform;
        rt.anchorMin = new Vector2(0.5f, 0.5f);
        rt.anchorMax = new Vector2(0.5f, 0.5f);
        rt.pivot = new Vector2(0.5f, 0.5f);
        rt.anchoredPosition = new Vector2(0f, y);
        rt.sizeDelta = new Vector2(500f, fontSize + 18f);
        return text;
    }

    static string FormatStats(string difficultyLabel, int deaths, float runSeconds)
    {
        int total = Mathf.Max(0, Mathf.FloorToInt(runSeconds));
        int minutes = total / 60;
        int seconds = total % 60;
        string deathWord = deaths == 1 ? "death" : "deaths";
        return difficultyLabel + "  ·  " + deaths + " " + deathWord + "  ·  " +
               minutes + ":" + seconds.ToString("00");
    }
}
