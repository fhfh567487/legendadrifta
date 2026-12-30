using UnityEngine;
using UnityEngine.SceneManagement;

/// <summary>
/// Spawns the selected car prefab at the CAR_SPAWN transform imported with the map.
/// Put this component on an empty GameObject in the race scene and assign Car Prefab.
/// </summary>
[DefaultExecutionOrder(-100)]
public sealed class DriftLegendsVehicleSpawner : MonoBehaviour
{
    [Header("Vehicle")]
    [SerializeField] private GameObject carPrefab;
    [SerializeField] private Transform spawnPoint;
    [SerializeField] private string spawnPointName = "CAR_SPAWN";
    [SerializeField] private bool spawnOnStart = true;
    [SerializeField] private float verticalOffset = 0.15f;

    [Header("Camera")]
    [SerializeField] private DriftLegendsChaseCamera chaseCamera;

    public GameObject SpawnedCar { get; private set; }

    private void Start()
    {
        if (spawnOnStart)
            SpawnCar();
    }

    public GameObject SpawnCar()
    {
        if (carPrefab == null)
        {
            Debug.LogError("[DRIFT LEGENDS] Assign the Supra FBX prefab to Car Prefab.", this);
            return null;
        }

        if (SpawnedCar != null)
            Destroy(SpawnedCar);

        Transform point = spawnPoint != null ? spawnPoint : FindSpawnPoint();
        if (point == null)
        {
            Debug.LogError(
                $"[DRIFT LEGENDS] Spawn point '{spawnPointName}' was not found. " +
                "Assign it in the Inspector or make sure the map FBX contains that Empty.",
                this);
            return null;
        }

        Vector3 position = point.position + point.up * verticalOffset;
        SpawnedCar = Instantiate(carPrefab, position, point.rotation);
        SpawnedCar.name = carPrefab.name + " (Player)";

        if (chaseCamera == null && Camera.main != null)
            chaseCamera = Camera.main.GetComponent<DriftLegendsChaseCamera>();

        if (chaseCamera != null)
            chaseCamera.SetTarget(SpawnedCar.transform);

        Debug.Log($"[DRIFT LEGENDS] Spawned {SpawnedCar.name} at {point.name}.", SpawnedCar);
        return SpawnedCar;
    }

    private Transform FindSpawnPoint()
    {
        // Search all loaded scene roots, including nested children inside the imported FBX.
        for (int sceneIndex = 0; sceneIndex < SceneManager.sceneCount; sceneIndex++)
        {
            Scene scene = SceneManager.GetSceneAt(sceneIndex);
            if (!scene.isLoaded)
                continue;

            foreach (GameObject root in scene.GetRootGameObjects())
            {
                Transform found = FindRecursive(root.transform, spawnPointName);
                if (found != null)
                    return found;
            }
        }

        return null;
    }

    private static Transform FindRecursive(Transform parent, string wantedName)
    {
        if (string.Equals(parent.name, wantedName, System.StringComparison.OrdinalIgnoreCase))
            return parent;

        for (int i = 0; i < parent.childCount; i++)
        {
            Transform found = FindRecursive(parent.GetChild(i), wantedName);
            if (found != null)
                return found;
        }

        return null;
    }
}
