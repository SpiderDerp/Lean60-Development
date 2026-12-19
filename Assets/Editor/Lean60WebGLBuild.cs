#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEngine;

public static class Lean60WebGLBuild
{
    const string OutputPath = "Builds/WebGL";

    [MenuItem("Lean60/Build WebGL")]
    public static void Build()
    {
        if (Directory.Exists(OutputPath))
            Directory.Delete(OutputPath, true);
        Directory.CreateDirectory(OutputPath);

        var options = new BuildPlayerOptions
        {
            scenes = EditorBuildSettingsScene.GetActiveSceneList(EditorBuildSettings.scenes),
            locationPathName = OutputPath,
            target = BuildTarget.WebGL,
            options = BuildOptions.None
        };

        var report = BuildPipeline.BuildPlayer(options);
        if (report.summary.result != BuildResult.Succeeded)
        {
            Debug.LogError("WebGL build failed: " + report.summary.result);
            EditorApplication.Exit(1);
            return;
        }

        Debug.Log("WebGL build succeeded: " + Path.GetFullPath(OutputPath));
        if (Application.isBatchMode)
            EditorApplication.Exit(0);
    }
}
#endif
