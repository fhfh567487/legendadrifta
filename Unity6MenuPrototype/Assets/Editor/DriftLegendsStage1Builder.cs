#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEditor.Build;

public static class DriftLegendsStage1Builder
{
    private const string SceneFolder = "Assets/Scenes";
    private const string ScenePath = SceneFolder + "/Stage1_GrayboxMenu.unity";

    [MenuItem("Drift Legends/Этап 1 — создать серый макет меню")]
    public static void BuildStage1()
    {
        if (!Directory.Exists(SceneFolder))
            Directory.CreateDirectory(SceneFolder);

        var scene = EditorSceneManager.NewScene(
            NewSceneSetup.EmptyScene,
            NewSceneMode.Single);

        var root = new GameObject("DriftLegends_Stage1_Menu");
        Undo.RegisterCreatedObjectUndo(root, "Create Drift Legends Stage 1 Menu");

        var menu = root.AddComponent<DriftLegendsMenu>();
        menu.BuildNow();

        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);

        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };

        AssetDatabase.SaveAssets();
        Debug.Log("Drift Legends Stage 1 greybox created: " + ScenePath);
        EditorUtility.DisplayDialog(
            "Drift Legends — этап 1",
            "Серый макет создан. Запусти сцену Stage1_GrayboxMenu.",
            "Хорошо");
    }
}
#endif
