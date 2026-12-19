using UnityEngine;

[RequireComponent(typeof(Rigidbody2D))]
public class GrappleController : MonoBehaviour
{
    [SerializeField] float maxDistance = 14f;
    [SerializeField] LayerMask grappleMask;
    [SerializeField] LineRenderer lineRenderer;
    [SerializeField] float ropeWidth = 0.05f;
    [SerializeField] float viewMargin = 0.25f;
    [SerializeField] float missExtendTime = 0.08f;
    [SerializeField] float missHoldTime = 0.04f;
    [SerializeField] float missRetractTime = 0.12f;

    DistanceJoint2D _joint;
    PlayerController _player;
    Rigidbody2D _anchorBody;
    Collider2D[] _ownColliders;

    bool _missActive;
    Vector2 _missOrigin;
    Vector2 _missEnd;
    float _missElapsed;
    float _missDuration;

    public bool IsAttached => _joint != null && _joint.enabled && _anchorBody != null;

    void Awake()
    {
        if (grappleMask.value == 0)
            grappleMask = LayerMask.GetMask("Ground");

        _ownColliders = GetComponentsInChildren<Collider2D>();
        _joint = gameObject.GetComponent<DistanceJoint2D>();
        if (_joint == null)
            _joint = gameObject.AddComponent<DistanceJoint2D>();

        _joint.enabled = false;
        _joint.autoConfigureDistance = false;
        _joint.autoConfigureConnectedAnchor = false;
        _joint.maxDistanceOnly = false;
        _joint.enableCollision = true;

        if (lineRenderer == null)
            lineRenderer = gameObject.GetComponent<LineRenderer>();
        if (lineRenderer == null)
            lineRenderer = gameObject.AddComponent<LineRenderer>();

        lineRenderer.positionCount = 2;
        lineRenderer.startWidth = ropeWidth;
        lineRenderer.endWidth = ropeWidth;
        lineRenderer.useWorldSpace = true;
        lineRenderer.textureMode = LineTextureMode.Stretch;
        var shader = Shader.Find("Lean60/SpriteUnlitDoubleSided");
        if (shader == null)
            shader = Shader.Find("Sprites/Default");
        if (shader != null)
            lineRenderer.material = new Material(shader);
        lineRenderer.startColor = Color.white;
        lineRenderer.endColor = Color.white;
        lineRenderer.enabled = false;
    }

    PlayerController Player
    {
        get
        {
            if (_player == null)
                _player = GetComponent<PlayerController>();
            return _player;
        }
    }

    void LateUpdate()
    {
        if (IsAttached)
        {
            _missActive = false;
            lineRenderer.useWorldSpace = true;
            lineRenderer.enabled = true;
            lineRenderer.SetPosition(0, transform.position);
            lineRenderer.SetPosition(1, _anchorBody.position);
            return;
        }

        if (_missActive)
        {
            _missElapsed += Time.deltaTime;
            float tipT = MissTipProgress(_missElapsed);
            Vector2 tip = Vector2.Lerp(_missOrigin, _missEnd, tipT);
            lineRenderer.useWorldSpace = true;
            lineRenderer.enabled = true;
            lineRenderer.SetPosition(0, transform.position);
            lineRenderer.SetPosition(1, tip);
            if (_missElapsed >= _missDuration)
            {
                _missActive = false;
                lineRenderer.enabled = false;
            }
            return;
        }

        lineRenderer.enabled = false;
    }

    float MissTipProgress(float elapsed)
    {
        float extend = Mathf.Max(0.001f, missExtendTime);
        float hold = Mathf.Max(0f, missHoldTime);
        float retract = Mathf.Max(0.001f, missRetractTime);

        if (elapsed <= extend)
            return elapsed / extend;
        if (elapsed <= extend + hold)
            return 1f;

        float retractElapsed = elapsed - extend - hold;
        return 1f - Mathf.Clamp01(retractElapsed / retract);
    }

    public void ToggleGrapple()
    {
        if (IsAttached)
            ForceRelease();
        else
            TryAttach();
    }

    void TryAttach()
    {
        if (Player == null)
            return;

        CancelMiss();

        float facing = Player.FacingSign;
        Vector2 origin = (Vector2)transform.position + new Vector2(facing * 0.6f, 0.1f);
        Vector2[] dirs =
        {
            new Vector2(facing, 0.15f).normalized,
            new Vector2(facing, 0.65f).normalized,
            new Vector2(facing, 1.2f).normalized,
            new Vector2(facing * 0.35f, 1f).normalized
        };

        if (!TryGetViewRect(out Rect view))
        {
            PlayMiss(origin, dirs[1]);
            return;
        }

        if (!view.Contains(origin))
        {
            PlayMiss(origin, dirs[1]);
            return;
        }

        for (int i = 0; i < dirs.Length; i++)
        {
            if (TryRay(origin, dirs[i], view))
                return;
        }

        PlayMiss(origin, dirs[1]);
    }

    bool TryGetViewRect(out Rect view)
    {
        view = default;
        var cam = Camera.main;
        if (cam == null || !cam.orthographic)
            return false;

        float halfH = cam.orthographicSize - viewMargin;
        float halfW = halfH * cam.aspect;
        if (halfH <= 0.01f || halfW <= 0.01f)
            return false;

        Vector3 c = cam.transform.position;
        view = new Rect(c.x - halfW, c.y - halfH, halfW * 2f, halfH * 2f);
        return true;
    }

    float ClipRayToView(Vector2 origin, Vector2 dir, Rect view, float maxLen)
    {
        float tMax = maxLen;
        if (Mathf.Abs(dir.x) > 0.0001f)
        {
            float tx = dir.x > 0f
                ? (view.xMax - origin.x) / dir.x
                : (view.xMin - origin.x) / dir.x;
            if (tx >= 0f)
                tMax = Mathf.Min(tMax, tx);
        }

        if (Mathf.Abs(dir.y) > 0.0001f)
        {
            float ty = dir.y > 0f
                ? (view.yMax - origin.y) / dir.y
                : (view.yMin - origin.y) / dir.y;
            if (ty >= 0f)
                tMax = Mathf.Min(tMax, ty);
        }

        return Mathf.Max(0f, tMax);
    }

    bool TryRay(Vector2 origin, Vector2 dir, Rect view)
    {
        float length = ClipRayToView(origin, dir, view, maxDistance);
        if (length < 0.05f)
            return false;

        RaycastHit2D[] hits = Physics2D.RaycastAll(origin, dir, length, grappleMask);
        for (int i = 0; i < hits.Length; i++)
        {
            var hit = hits[i];
            if (hit.collider == null || hit.collider.isTrigger)
                continue;
            if (IsOwnCollider(hit.collider))
                continue;
            if (hit.collider.CompareTag("Player"))
                continue;
            if (!view.Contains(hit.point))
                continue;

            AttachAt(hit.point);
            return true;
        }

        return false;
    }

    void PlayMiss(Vector2 origin, Vector2 dir)
    {
        float length = maxDistance;
        if (TryGetViewRect(out Rect view) && view.Contains(origin))
            length = ClipRayToView(origin, dir, view, maxDistance);

        length = Mathf.Max(0.5f, length);
        _missOrigin = origin;
        _missEnd = origin + dir.normalized * length;
        _missElapsed = 0f;
        _missDuration = Mathf.Max(0.001f, missExtendTime) + Mathf.Max(0f, missHoldTime) + Mathf.Max(0.001f, missRetractTime);
        _missActive = true;
    }

    void CancelMiss()
    {
        _missActive = false;
        if (!IsAttached && lineRenderer != null)
            lineRenderer.enabled = false;
    }

    bool IsOwnCollider(Collider2D collider)
    {
        if (collider.transform == transform || collider.transform.IsChildOf(transform))
            return true;
        if (_ownColliders == null)
            return false;
        for (int i = 0; i < _ownColliders.Length; i++)
        {
            if (_ownColliders[i] == collider)
                return true;
        }

        return false;
    }

    void AttachAt(Vector2 worldPoint)
    {
        CancelMiss();

        if (_anchorBody == null)
        {
            var anchorGo = new GameObject("GrappleAnchor");
            _anchorBody = anchorGo.AddComponent<Rigidbody2D>();
        }

        _anchorBody.bodyType = RigidbodyType2D.Kinematic;
        _anchorBody.gravityScale = 0f;
        _anchorBody.simulated = true;
        _anchorBody.position = worldPoint;
        _anchorBody.transform.position = worldPoint;

        _joint.connectedBody = _anchorBody;
        _joint.connectedAnchor = Vector2.zero;
        _joint.distance = Vector2.Distance((Vector2)transform.position, worldPoint);
        _joint.enabled = true;
    }

    public void ForceRelease()
    {
        CancelMiss();

        if (_joint != null)
        {
            _joint.enabled = false;
            _joint.connectedBody = null;
        }

        if (_anchorBody != null)
            Destroy(_anchorBody.gameObject);

        _anchorBody = null;
        if (lineRenderer != null)
            lineRenderer.enabled = false;
    }

    void OnDisable()
    {
        ForceRelease();
    }
}
