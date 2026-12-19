#if UNITY_EDITOR
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.InputSystem.UI;
using UnityEngine.SceneManagement;
using UnityEngine.UI;

/// <summary>
/// Builds an editable title screen hierarchy in Title.unity.
/// Menu: Lean60/Build Title Screen
/// </summary>
public static class Lean60TitleBuilder
{
    const string ScenePath = "Assets/Scenes/Title.unity";

    [InitializeOnLoadMethod]
    static void AutoBuildIfMissing()
    {
        EditorApplication.delayCall += () =>
        {
            if (Application.isPlaying || EditorApplication.isPlayingOrWillChangePlaymode)
                return;
            if (!System.IO.File.Exists(ScenePath))
                return;
            if (System.IO.File.ReadAllText(ScenePath).Contains("m_Name: TitleCanvas"))
                return;
            BuildWithoutSwitching();
        };
    }

    [MenuItem("Lean60/Build Title Screen")]
    public static void Build()
    {
        BuildWithoutSwitching();
    }

    static void BuildWithoutSwitching()
    {
        var existing = SceneManager.GetSceneByPath(ScenePath);
        bool wasLoaded = existing.IsValid() && existing.isLoaded;
        var previousActive = SceneManager.GetActiveScene();

        var scene = wasLoaded ? existing : EditorSceneManager.OpenScene(ScenePath, OpenSceneMode.Additive);
        SceneManager.SetActiveScene(scene);
        BuildInto(scene);
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene);

        if (previousActive.IsValid() && previousActive.isLoaded && previousActive != scene)
            SceneManager.SetActiveScene(previousActive);
        if (!wasLoaded)
            EditorSceneManager.CloseScene(scene, true);

        Debug.Log("Lean60 title screen built in Title.unity. Assign a sprite to TitleImage, then tweak layout in the Inspector.");
    }

    static void BuildInto(Scene scene)
    {
        foreach (var root in scene.GetRootGameObjects())
        {
            if (root.name == "TitleCanvas")
                Object.DestroyImmediate(root);
        }

        EnsureEventSystem(scene);

        var canvasGo = new GameObject("TitleCanvas");
        var canvas = canvasGo.AddComponent<Canvas>();
        canvas.renderMode = RenderMode.ScreenSpaceOverlay;
        var scaler = canvasGo.AddComponent<CanvasScaler>();
        scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
        scaler.referenceResolution = new Vector2(1280f, 720f);
        scaler.matchWidthOrHeight = 0.5f;
        canvasGo.AddComponent<GraphicRaycaster>();

        CreateTitleImage(canvasGo.transform);
        var playButton = CreateTextLink(canvasGo.transform, "PlayButton", "play", new Vector2(0.5f, 0.28f), new Vector2(280f, 72f), 32);
        var difficultyPanel = CreateDifficultyPanel(canvasGo.transform);
        var easyButton = difficultyPanel.transform.Find("EasyButton").GetComponent<Button>();
        var hardButton = difficultyPanel.transform.Find("HardButton").GetComponent<Button>();
        var muteButton = CreateTextLink(canvasGo.transform, "MuteButton", "sound on", new Vector2(1f, 1f), new Vector2(140f, 48f), 16);
        var muteRt = muteButton.GetComponent<RectTransform>();
        muteRt.pivot = new Vector2(1f, 1f);
        muteRt.anchoredPosition = new Vector2(-24f, -24f);
        var muteLabel = muteButton.GetComponent<Text>();

        TitleMenu menu = null;
        foreach (var root in scene.GetRootGameObjects())
        {
            menu = root.GetComponentInChildren<TitleMenu>(true);
            if (menu != null)
                break;
        }
        if (menu == null)
        {
            var menuGo = new GameObject("TitleMenu");
            menu = menuGo.AddComponent<TitleMenu>();
        }

        var so = new SerializedObject(menu);
        so.FindProperty("playButton").objectReferenceValue = playButton;
        so.FindProperty("difficultyPanel").objectReferenceValue = difficultyPanel;
        so.FindProperty("easyButton").objectReferenceValue = easyButton;
        so.FindProperty("hardButton").objectReferenceValue = hardButton;
        so.FindProperty("muteButton").objectReferenceValue = muteButton;
        so.FindProperty("muteLabel").objectReferenceValue = muteLabel;
        so.FindProperty("muteImage").objectReferenceValue = null;
        so.ApplyModifiedPropertiesWithoutUndo();
    }

    static void CreateTitleImage(Transform parent)
    {
        var go = new GameObject("TitleImage");
        go.transform.SetParent(parent, false);
        var image = go.AddComponent<Image>();
        image.color = Color.white;
        image.raycastTarget = false;
        var rt = image.rectTransform;
        rt.anchorMin = Vector2.zero;
        rt.anchorMax = Vector2.one;
        rt.offsetMin = Vector2.zero;
        rt.offsetMax = Vector2.zero;
    }

    static GameObject CreateDifficultyPanel(Transform parent)
    {
        var panel = new GameObject("DifficultyPanel");
        panel.transform.SetParent(parent, false);
        var rt = panel.AddComponent<RectTransform>();
        rt.anchorMin = new Vector2(0.5f, 0.28f);
        rt.anchorMax = new Vector2(0.5f, 0.28f);
        rt.pivot = new Vector2(0.5f, 0.5f);
        rt.anchoredPosition = Vector2.zero;
        rt.sizeDelta = new Vector2(320f, 180f);

        CreateTextLink(panel.transform, "EasyButton", "easy", new Vector2(0.5f, 0.72f), new Vector2(280f, 72f), 32);
        CreateTextLink(panel.transform, "HardButton", "hard", new Vector2(0.5f, 0.28f), new Vector2(280f, 72f), 32);
        panel.SetActive(false);
        return panel;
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

    static void EnsureEventSystem(Scene scene)
    {
        foreach (var root in scene.GetRootGameObjects())
        {
            if (root.GetComponentInChildren<EventSystem>(true) != null)
                return;
        }

        var es = new GameObject("EventSystem");
        es.AddComponent<EventSystem>();
        es.AddComponent<InputSystemUIInputModule>();
    }
}
#endif
