#if UNITY_EDITOR
using System;
using System.IO;
using System.Collections.Generic;
using UnityEditor;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.SceneManagement;
using UnityEngine.UI;
using TMPro;

public static class DriftLegendsStage7Builder
{
    private const string Folder = "Assets/Scenes";
    private const string ScenePath = Folder + "/Stage7_FinalTokyoMenu.unity";

    [MenuItem("Drift Legends/Этап 7 — финальная сцена и оптимизация")]
    public static void BuildFinalMenu()
    {
        if (!System.IO.Directory.Exists(Folder))
            System.IO.Directory.CreateDirectory(Folder);

        var scene = EditorSceneManager.NewScene(
            NewSceneSetup.EmptyScene, NewSceneMode.Single);

        var root = new GameObject("DRIFT LEGENDS — final Tokyo menu");
        root.AddComponent<ProceduralTokyoEnvironment>();
        root.AddComponent<TokyoCinematicLighting>();
        root.AddComponent<DriftLegendsMenu>().BuildNow();
        root.AddComponent<DriftLegendsGameData>();
        root.AddComponent<DriftLegendsPerformanceSettings>();
        root.AddComponent<DriftLegendsResponsiveLayout>();
        root.AddComponent<DriftLegendsStage6Menu>();
        root.AddComponent<DriftLegendsMenuPolish>();

        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene, ScenePath);
        EditorBuildSettings.scenes = new[]
        {
            new EditorBuildSettingsScene(ScenePath, true)
        };
        AssetDatabase.SaveAssets();

        string report = ValidateRoot(root);
        Debug.Log(report);
        EditorUtility.DisplayDialog(
            "DRIFT LEGENDS — этап 7",
            "Создана финальная сцена Stage7_FinalTokyoMenu.\n\n" + report +
            "\n\nОткрой сцену и нажми Play для проверки в редакторе.",
            "Готово");
    }

    /// <summary>
    /// Headless CI entry point. Regenerates the final scene and exports a Windows player.
    /// </summary>
    public static void BuildAndExport()
    {
        try
        {
            if (!System.IO.Directory.Exists(Folder))
                System.IO.Directory.CreateDirectory(Folder);

            var scene = EditorSceneManager.NewScene(
                NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var root = new GameObject("DRIFT LEGENDS — final Tokyo menu");
            root.AddComponent<ProceduralTokyoEnvironment>();
            root.AddComponent<TokyoCinematicLighting>();
            root.AddComponent<DriftLegendsMenu>().BuildNow();
            root.AddComponent<DriftLegendsGameData>();
            root.AddComponent<DriftLegendsPerformanceSettings>();
            root.AddComponent<DriftLegendsResponsiveLayout>();
            root.AddComponent<DriftLegendsStage6Menu>();
            root.AddComponent<DriftLegendsMenuPolish>();

            EditorSceneManager.MarkSceneDirty(scene);
            if (!EditorSceneManager.SaveScene(scene, ScenePath))
                throw new Exception("Could not save generated final scene: " + ScenePath);

            string projectRoot = Directory.GetParent(Application.dataPath).FullName;
            string buildDirectory = Path.Combine(projectRoot, "BuildOutput");
            Directory.CreateDirectory(buildDirectory);

            // Windows Mono players can be cross-compiled by the Linux GameCI editor.
            PlayerSettings.SetScriptingBackend(
                BuildTargetGroup.Standalone, ScriptingImplementation.Mono);

            var options = new BuildPlayerOptions
            {
                scenes = new[] { ScenePath },
                locationPathName = Path.Combine(
                    buildDirectory, "DRIFT LEGENDS.exe"),
                target = BuildTarget.StandaloneWindows64,
                options = BuildOptions.None
            };

            BuildReport report = BuildPipeline.BuildPlayer(options);
            if (report.summary.result != BuildResult.Succeeded)
            {
                Debug.LogError("DRIFT LEGENDS Windows build failed: " +
                    report.summary.result + ", errors: " + report.summary.totalErrors);
                EditorApplication.Exit(1);
                return;
            }

            File.WriteAllText(
                Path.Combine(buildDirectory, "BUILD_INFO.txt"),
                "DRIFT LEGENDS — Unity 6 Windows build\n" +
                "Unity version: " + Application.unityVersion + "\n" +
                "Build result: " + report.summary.result + "\n" +
                "Warnings: " + report.summary.totalWarnings + "\n" +
                "Errors: " + report.summary.totalErrors + "\n");

            Debug.Log("DRIFT LEGENDS Windows build completed: " +
                report.summary.totalSize + " bytes");
            EditorApplication.Exit(0);
        }
        catch (Exception exception)
        {
            Debug.LogException(exception);
            EditorApplication.Exit(1);
        }
    }

    [MenuItem("Drift Legends/Проверить активную сцену")]
    public static void ValidateActiveScene()
    {
        GameObject[] roots = SceneManager.GetActiveScene().GetRootGameObjects();
        foreach (var root in roots)
        {
            if (root.GetComponent<DriftLegendsStage6Menu>() != null)
            {
                string report = ValidateRoot(root);
                Debug.Log(report);
                EditorUtility.DisplayDialog("DRIFT LEGENDS — проверка сцены", report, "Закрыть");
                return;
            }
        }

        EditorUtility.DisplayDialog(
            "DRIFT LEGENDS — проверка сцены",
            "Не найден объект с DriftLegendsStage6Menu. Открой Stage7_FinalTokyoMenu.",
            "Закрыть");
    }

    private static string ValidateRoot(GameObject root)
    {
        var errors = new List<string>();
        var buttons = root.GetComponentsInChildren<Button>(true);
        var buttonNames = new HashSet<string>();
        foreach (var button in buttons)
            buttonNames.Add(button.gameObject.name);

        string[] requiredButtons =
        {
            "Начать гонку", "Гараж", "Тюнинг", "Кейсы", "Выбор карт",
            "Настройки", "Выход", "Money", "Stars", "Discord"
        };

        foreach (string required in requiredButtons)
        {
            if (!buttonNames.Contains(required))
                errors.Add("Нет кнопки: " + required);
        }

        if (root.GetComponent<ProceduralTokyoEnvironment>() == null)
            errors.Add("Нет ProceduralTokyoEnvironment.");
        if (root.GetComponent<TokyoCinematicLighting>() == null)
            errors.Add("Нет TokyoCinematicLighting.");
        if (root.GetComponent<DriftLegendsMenu>() == null)
            errors.Add("Нет DriftLegendsMenu.");
        if (root.GetComponent<DriftLegendsGameData>() == null)
            errors.Add("Нет DriftLegendsGameData.");
        if (root.GetComponent<DriftLegendsStage6Menu>() == null)
            errors.Add("Нет DriftLegendsStage6Menu.");
        if (root.GetComponent<DriftLegendsPerformanceSettings>() == null)
            errors.Add("Нет DriftLegendsPerformanceSettings.");
        if (root.GetComponent<DriftLegendsResponsiveLayout>() == null)
            errors.Add("Нет DriftLegendsResponsiveLayout.");

        if (root.GetComponentInChildren<Canvas>(true) == null)
            errors.Add("Не найден Canvas.");
        if (root.GetComponentInChildren<EventSystem>(true) == null)
            errors.Add("Не найден EventSystem.");
        if (TMP_Settings.defaultFontAsset == null)
            errors.Add("Не найден TMP-шрифт. Импортируй Window → TextMeshPro → Import TMP Essential Resources.");

        if (errors.Count == 0)
        {
            return "ПРОВЕРКА СТРУКТУРЫ: OK\n" +
                   "Кнопки меню: " + buttons.Length + "\n" +
                   "Canvas и EventSystem найдены.\n" +
                   "Камера и 3D-окружение создаются процедурно при запуске.";
        }

        return "ПРОВЕРКА НАЙДЕНА ПРОБЛЕМЫ:\n• " + string.Join("\n• ", errors);
    }
}
#endif
