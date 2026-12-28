#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class DriftLegendsStage6Builder
{
    private const string Folder = "Assets/Scenes";
    private const string ScenePath = Folder + "/Stage6_FunctionalMenu.unity";

    [MenuItem("Drift Legends/Этап 6 — рабочее меню и сохранения")]
    public static void Build()
    {
        if (!Directory.Exists(Folder)) Directory.CreateDirectory(Folder);
        var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var root = new GameObject("DRIFT LEGENDS — functional Tokyo menu");
        root.AddComponent<ProceduralTokyoEnvironment>();
        root.AddComponent<TokyoCinematicLighting>();
        root.AddComponent<DriftLegendsMenu>().BuildNow();
        root.AddComponent<DriftLegendsGameData>();
        root.AddComponent<DriftLegendsStage6Menu>();
        root.AddComponent<DriftLegendsMenuPolish>();
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("DRIFT LEGENDS — этап 6",
            "Создано функциональное меню: гараж, выбор трасс, тюнинг, кейсы, настройки и JSON-сохранение. Открой Stage6_FunctionalMenu и нажми Play.",
            "Готово");
    }
}
#endif
