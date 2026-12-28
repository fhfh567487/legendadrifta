#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class DriftLegendsStage5Builder
{
    private const string Folder = "Assets/Scenes";
    private const string ScenePath = Folder + "/Stage5_TokyoPolishedMenu.unity";

    [MenuItem("Drift Legends/Этап 5 — финальный UI, анимации и звук")]
    public static void Build()
    {
        if (!Directory.Exists(Folder)) Directory.CreateDirectory(Folder);
        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var root = new GameObject("DRIFT LEGENDS — polished Tokyo menu");
        root.AddComponent<ProceduralTokyoEnvironment>();
        root.AddComponent<TokyoCinematicLighting>();
        root.AddComponent<DriftLegendsMenu>().BuildNow();
        root.AddComponent<DriftLegendsMenuPolish>();
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("DRIFT LEGENDS — этап 5",
            "Добавлены неоновая тема меню, наклон кнопок, hover-анимации и процедурные UI-звуки. Открой Stage5_TokyoPolishedMenu и нажми Play.",
            "Готово");
    }
}
#endif
