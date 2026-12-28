#if UNITY_EDITOR
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

public static class DriftLegendsStage3ProceduralBuilder
{
    const string Folder="Assets/Scenes";
    const string PathName=Folder+"/Stage3_TokyoProceduralMenu.unity";
    [MenuItem("Drift Legends/Этап 3 — создать Токио без Blender")]
    public static void Build()
    {
        if(!Directory.Exists(Folder))Directory.CreateDirectory(Folder);
        var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
        var root=new GameObject("DRIFT LEGENDS — Procedural Tokyo");
        root.AddComponent<ProceduralTokyoEnvironment>();
        root.AddComponent<DriftLegendsMenu>().BuildNow();
        EditorSceneManager.MarkSceneDirty(scene);
        EditorSceneManager.SaveScene(scene,PathName);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(PathName,true)};
        AssetDatabase.SaveAssets();
        EditorUtility.DisplayDialog("DRIFT LEGENDS — этап 3","Токио и меню созданы средствами Unity. Blender не нужен. Запусти Stage3_TokyoProceduralMenu.","Отлично");
    }
}
#endif