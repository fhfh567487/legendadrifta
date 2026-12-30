using UnityEngine;

/// <summary>
/// Simple smooth third-person chase camera for DRIFT LEGENDS.
/// Add to the Main Camera, then assign a target at runtime via SetTarget.
/// </summary>
[RequireComponent(typeof(Camera))]
public sealed class DriftLegendsChaseCamera : MonoBehaviour
{
    [SerializeField] private Transform target;
    [SerializeField] private Vector3 localOffset = new Vector3(0f, 3.4f, -7.5f);
    [SerializeField] private float positionSmoothTime = 0.12f;
    [SerializeField] private float rotationSharpness = 8f;
    [SerializeField] private float lookAhead = 4f;
    [SerializeField] private float fieldOfView = 65f;

    private Vector3 velocity;

    public void SetTarget(Transform newTarget)
    {
        target = newTarget;
    }

    private void Awake()
    {
        GetComponent<Camera>().fieldOfView = fieldOfView;
    }

    private void LateUpdate()
    {
        if (target == null)
            return;

        Vector3 desiredPosition = target.TransformPoint(localOffset);
        transform.position = Vector3.SmoothDamp(
            transform.position, desiredPosition, ref velocity, positionSmoothTime);

        Vector3 lookPoint = target.position + target.forward * lookAhead + Vector3.up * 1.1f;
        Vector3 direction = lookPoint - transform.position;
        if (direction.sqrMagnitude < 0.001f)
            return;

        Quaternion desiredRotation = Quaternion.LookRotation(direction.normalized, Vector3.up);
        transform.rotation = Quaternion.Slerp(
            transform.rotation, desiredRotation, 1f - Mathf.Exp(-rotationSharpness * Time.deltaTime));
    }
}
