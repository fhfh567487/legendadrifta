#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class DriftLegendsStage4Builder
{
    const string Folder = "Assets/Scenes";
    const string ScenePath = Folder + "/Stage4_TokyoCinematicMenu.unity";

    [MenuItem("Drift Legends/Этап 4 — кинематографичный свет и камера")]
    public static void Build()
    {
        if (!Directory.Exists(Folder)) Directory.CreateDirectory(Folder);
        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var root = new GameObject("DRIFT LEGENDS — Tokyo cinematic scene");
        root.AddComponent<ProceduralTokyoEnvironment>();
        root.AddComponent<TokyoCinematicLighting>();
        root.AddComponent<DriftLegendsMenu>().BuildNow();
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("DRIFT LEGENDS — этап 4",
            "Кинематографичная камера, цветные прожекторы и неоновые отражения добавлены. Открой Stage4_TokyoCinematicMenu и нажми Play.",
            "Готово");
    }
}
#endif