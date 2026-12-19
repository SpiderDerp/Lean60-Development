using System.Collections;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.InputSystem.UI;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

public class TitleMenu : MonoBehaviour
{
    [SerializeField] Button playButton;
    [SerializeField] GameObject difficultyPanel;
    [SerializeField] Button easyButton;
    [SerializeField] Button hardButton;
    [SerializeField] Button muteButton;
    [SerializeField] Text muteLabel;
    [SerializeField] Image muteImage;
    [SerializeField] Sprite soundOnSprite;
    [SerializeField] Sprite mutedSprite;

    GameObject _audioGate;
    Image _fadeOverlay;

    void Awake()
    {
        Time.timeScale = 1f;
        EnsureCamera();
        EnsureEventSystem();
        WireButtons();
        RefreshMuteUi();
        Lean60Audio.Apply();

        bool returningFromWin = GameSession.LastWin;
        GameSession.LastWin = false;

        if (playButton != null)
            playButton.gameObject.SetActive(returningFromWin);

        if (!returningFromWin)
            BuildAudioGate();

        if (returningFromWin)
            StartCoroutine(FadeInFromBlack());
    }

    void WireButtons()
    {
        if (playButton != null)
        {
            playButton.onClick.RemoveAllListeners();
            playButton.onClick.AddListener(ShowDifficulty);
        }

        if (easyButton != null)
        {
            easyButton.onClick.RemoveAllListeners();
            easyButton.onClick.AddListener(() => StartGame(GameSession.Difficulty.Normal));
        }

        if (hardButton != null)
        {
            hardButton.onClick.RemoveAllListeners();
            hardButton.onClick.AddListener(() => StartGame(GameSession.Difficulty.Hard));
        }

        if (muteButton != null)
        {
            muteButton.onClick.RemoveAllListeners();
            muteButton.onClick.AddListener(ToggleMute);
        }

        if (difficultyPanel != null)
            difficultyPanel.SetActive(false);
    }

    void BuildAudioGate()
    {
        Transform parent = playButton != null
            ? playButton.transform.parent
            : transform;

        // Match the play button's screen position; stack warning + stay muted below it.
        Vector2 playAnchor = new Vector2(0.5f, 0.28f);
        Vector2 playPos = Vector2.zero;
        if (playButton != null)
        {
            var playRt = playButton.GetComponent<RectTransform>();
            if (playRt != null)
            {
                playAnchor = playRt.anchorMin;
                playPos = playRt.anchoredPosition;
            }
        }

        _audioGate = new GameObject("AudioGate");
        _audioGate.transform.SetParent(parent, false);
        var rt = _audioGate.AddComponent<RectTransform>();
        rt.anchorMin = playAnchor;
        rt.anchorMax = playAnchor;
        rt.pivot = new Vector2(0.5f, 0.5f);
        rt.anchoredPosition = playPos;
        rt.sizeDelta = new Vector2(520f, 160f);

        var unmute = CreateTextLink(_audioGate.transform, "UnmuteButton", "unmute audio",
            new Vector2(0.5f, 0.5f), new Vector2(420f, 72f), 32);
        unmute.GetComponent<RectTransform>().anchoredPosition = Vector2.zero;
        unmute.onClick.AddListener(() => ResolveAudioGate(unmute: true));

        var warningGo = new GameObject("VolumeWarning");
        warningGo.transform.SetParent(_audioGate.transform, false);
        var warning = warningGo.AddComponent<Text>();
        warning.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
        if (warning.font == null)
            warning.font = Font.CreateDynamicFontFromOSFont("Arial", 14);
        warning.fontSize = 14;
        warning.alignment = TextAnchor.MiddleCenter;
        warning.color = new Color(1f, 1f, 1f, 0.55f);
        warning.text = "heads up: loud music. turn your volume down first.";
        warning.raycastTarget = false;
        var warningRt = warning.rectTransform;
        warningRt.anchorMin = new Vector2(0.5f, 0.5f);
        warningRt.anchorMax = new Vector2(0.5f, 0.5f);
        warningRt.pivot = new Vector2(0.5f, 0.5f);
        warningRt.anchoredPosition = new Vector2(0f, -48f);
        warningRt.sizeDelta = new Vector2(480f, 36f);

        var stayMuted = CreateTextLink(_audioGate.transform, "StayMutedButton", "stay muted",
            new Vector2(0.5f, 0.5f), new Vector2(280f, 40f), 18);
        stayMuted.GetComponent<RectTransform>().anchoredPosition = new Vector2(0f, -88f);
        stayMuted.onClick.AddListener(() => ResolveAudioGate(unmute: false));
    }

    void ResolveAudioGate(bool unmute)
    {
        if (unmute)
            Lean60Audio.SetMuted(false);
        else
            Lean60Audio.SetMuted(true);

        RefreshMuteUi();

        if (_audioGate != null)
            _audioGate.SetActive(false);

        if (playButton != null)
            playButton.gameObject.SetActive(true);
    }

    void ShowDifficulty()
    {
        if (playButton != null)
            playButton.gameObject.SetActive(false);
        if (difficultyPanel != null)
            difficultyPanel.SetActive(true);
    }

    void StartGame(GameSession.Difficulty difficulty)
    {
        GameSession.Selected = difficulty;
        GameSession.HasChosen = true;
        long ticks = System.DateTime.UtcNow.Ticks;
        GameSession.RunSeed = (int)(ticks ^ (ticks >> 32));
        SceneManager.LoadScene("Level");
    }

    void ToggleMute()
    {
        Lean60Audio.Toggle();
        RefreshMuteUi();
    }

    void RefreshMuteUi()
    {
        bool muted = Lean60Audio.Muted;
        if (muteLabel != null)
            muteLabel.text = muted ? "muted" : "sound on";

        if (muteImage != null)
        {
            Sprite sprite = muted ? mutedSprite : soundOnSprite;
            if (sprite != null)
            {
                muteImage.sprite = sprite;
                muteImage.enabled = true;
            }
        }
    }

    IEnumerator FadeInFromBlack()
    {
        EnsureFadeOverlay();
        if (_fadeOverlay == null)
            yield break;

        _fadeOverlay.gameObject.SetActive(true);
        var color = _fadeOverlay.color;
        color.a = 1f;
        _fadeOverlay.color = color;

        const float duration = 0.85f;
        float t = 0f;
        while (t < duration)
        {
            t += Time.unscaledDeltaTime;
            color.a = Mathf.Lerp(1f, 0f, Mathf.Clamp01(t / duration));
            _fadeOverlay.color = color;
            yield return null;
        }

        color.a = 0f;
        _fadeOverlay.color = color;
        _fadeOverlay.gameObject.SetActive(false);
    }

    void EnsureFadeOverlay()
    {
        if (_fadeOverlay != null)
            return;

        Transform parent = playButton != null
            ? playButton.transform.parent
            : transform;

        var go = new GameObject("TitleFade");
        go.transform.SetParent(parent, false);
        go.transform.SetAsLastSibling();
        _fadeOverlay = go.AddComponent<Image>();
        _fadeOverlay.color = new Color(0f, 0f, 0f, 0f);
        _fadeOverlay.raycastTarget = false;
        var rt = _fadeOverlay.rectTransform;
        rt.anchorMin = Vector2.zero;
        rt.anchorMax = Vector2.one;
        rt.offsetMin = Vector2.zero;
        rt.offsetMax = Vector2.zero;
        go.SetActive(false);
    }

    static Button CreateTextLink(Transform parent, string name, string label, Vector2 anchor, Vector2 size, int fontSize)
    {
        var go = new GameObject(name);
        go.transform.SetParent(parent, false);

        var text = go.AddComponent<Text>();
        text.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
        if (text.font == null)
            text.font = Font.CreateDynamicFontFromOSFont("Arial", fontSize);
        text.fontSize = fontSize;
        text.alignment = TextAnchor.MiddleCenter;
        text.color = Color.white;
        text.text = label;
        text.raycastTarget = true;

        var button = go.AddComponent<Button>();
        button.targetGraphic = text;
        button.transition = Selectable.Transition.ColorTint;
        var colors = button.colors;
        colors.normalColor = Color.white;
        colors.highlightedColor = new Color(0.85f, 0.85f, 0.85f, 1f);
        colors.pressedColor = new Color(0.7f, 0.7f, 0.7f, 1f);
        colors.selectedColor = Color.white;
        colors.disabledColor = new Color(1f, 1f, 1f, 0.4f);
        button.colors = colors;

        var rt = go.GetComponent<RectTransform>();
        rt.anchorMin = anchor;
        rt.anchorMax = anchor;
        rt.pivot = new Vector2(0.5f, 0.5f);
        rt.anchoredPosition = Vector2.zero;
        rt.sizeDelta = size;
        return button;
    }

    static void EnsureCamera()
    {
        if (Camera.main != null)
            return;

        var go = new GameObject("Main Camera");
        go.tag = "MainCamera";
        var cam = go.AddComponent<Camera>();
        cam.orthographic = true;
        cam.orthographicSize = 6f;
        cam.clearFlags = CameraClearFlags.SolidColor;
        cam.backgroundColor = Color.black;
        go.AddComponent<AudioListener>();
    }

    static void EnsureEventSystem()
    {
        if (FindFirstObjectByType<EventSystem>() != null)
            return;
        var es = new GameObject("EventSystem");
        es.AddComponent<EventSystem>();
        es.AddComponent<InputSystemUIInputModule>();
    }
}
