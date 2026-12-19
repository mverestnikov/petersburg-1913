"""Offline retarget of the CMU 07_03 walk (cgspeed BVH, ZYX channels)."""

from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation


def capture(path):
    hierarchy, frames = Path(path).read_text().split("MOTION")
    count, interval, data = frames.strip().split("\n", 2)
    samples = np.loadtxt(data.splitlines())
    assert len(samples) == int(count.split()[-1])
    stack, rotations, points = [], {}, {}
    cursor = 3
    for line in hierarchy.splitlines():
        words = line.split()
        if not words:
            continue
        if words[0] in ("ROOT", "JOINT", "End"):
            name = words[1]
        elif words[0] == "{":
            stack.append(name)
        elif words[0] == "}":
            stack.pop()
        elif words[0] == "OFFSET":
            offset = np.array(words[1:], float)
        elif words[0] == "CHANNELS":
            assert words[-3:] == ["Zrotation", "Yrotation", "Xrotation"]
            rot = Rotation.from_euler(
                "ZYX", samples[:, cursor : cursor + 3], degrees=True
            ).as_matrix()
            cursor += 3
            if len(stack) > 1:
                parent = stack[-2]
                points[name] = points[parent] + rotations[parent] @ offset
                rot = rotations[parent] @ rot
            else:
                points[name] = samples[:, :3]
            rotations[name] = rot
    assert cursor == samples.shape[1]
    return points, rotations, float(interval.split()[-1])


def walk(body, vertices, joints, weights, attr, arm_axes):
    # A full stride between matching poses. Keep the recorded frame interval.
    points, rotations, dt = capture("07_03.bvh")
    frames = np.arange(194, 338)
    times = (frames - frames[0]) * dt
    nodes = body.d["nodes"]
    skin = body.d["skins"][0]
    ids = {nodes[i]["name"]: i for i in skin["joints"]}
    inv = body.get(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    rest = dict(zip(skin["joints"], np.linalg.inv(inv)))
    parents = {child: i for i in rest for child in nodes[i].get("children", [])}
    mapping = {
        "pelvis": "Hips",
        "spine_01": "LowerBack",
        "spine_02": "Spine",
        "spine_03": "Spine1",
        "neck_01": "Neck1",
        "Head": "Head",
    }
    # Orient the capture path along Godot model +Z. The BVH head marker
    # frame differs from the upright Quaternius head bind frame.
    delta = points["Hips"][-1] - points["Hips"][0]
    facing = Rotation.from_euler("y", -np.arctan2(delta[0], delta[2])).as_matrix()
    head_bind = (
        Rotation.from_matrix(facing @ rotations["Head"][frames]).mean().as_matrix()
    )
    correction = {"Head": head_bind.T}
    # The target spine bows forward in bind pose. Calibrate its sagittal
    # axes once, retaining the capture's frame-to-frame motion and twist.
    hip = (rest[ids["thigh_l"]][:3, 3] + rest[ids["thigh_r"]][:3, 3]) / 2
    for bone, child in [
        ("pelvis", "spine_01"),
        ("spine_01", "spine_02"),
        ("spine_02", "spine_03"),
        ("spine_03", "neck_01"),
    ]:
        axis = rest[ids[child]][:3, 3] - rest[ids[bone]][:3, 3]
        pitch = np.arctan2(axis[2], axis[1])
        if bone == "pelvis":
            # Use the joint midpoint, not the rig-specific pelvis origin.
            # Retain up to 12 mm of lumbar offset for a 10 cm segment.
            axis = rest[ids[child]][:3, 3] - hip
            pitch = max(0., np.arctan2(axis[2], axis[1]) - np.arctan(0.12))
        correction[bone] = Rotation.from_euler("x", -pitch).as_matrix()
    for side, prefix in [("l", "Left"), ("r", "Right")]:
        for bone, source in [
            ("upperarm", "Arm"),
            ("lowerarm", "ForeArm"),
            ("hand", "Hand"),
            ("thigh", "UpLeg"),
            ("calf", "Leg"),
            ("foot", "Foot"),
            ("ball", "ToeBase"),
        ]:
            mapping[bone + "_" + side] = prefix + source
        # The BVH reference has splayed legs. Resolve that basis from the
        # femur offset, before applying the measured global orientations.
        femur = rotations[prefix + "UpLeg"][0].T @ (
            points[prefix + "Leg"][0] - points[prefix + "UpLeg"][0]
        )
        basis = Rotation.from_euler("z", np.arctan2(femur[0], -femur[1])).as_matrix()
        for bone in ["thigh", "calf", "foot", "ball"]:
            correction[bone + "_" + side] = basis
        # Both the femur and the shin can be inclined in the target bind pose.
        for segment, end in [("thigh_", "calf_"), ("calf_", "foot_")]:
            axis = rest[ids[end + side]][:3, 3] - rest[ids[segment + side]][:3, 3]
            correction[segment + side] = (
                basis @ Rotation.from_euler("x", -np.arctan2(-axis[2], -axis[1])).as_matrix()
            )

    # Strip linear travel for the character controller, retaining weight transfer.
    hips = points["Hips"][frames] @ facing.T
    scale = sum(
        np.linalg.norm(nodes[ids[k]]["translation"]) for k in ("calf_l", "foot_l")
    ) / sum(
        np.linalg.norm(points[a][0] - points[b][0])
        for a, b in [("LeftFoot", "LeftLeg"), ("LeftLeg", "LeftUpLeg")]
    )
    travel = (hips - np.linspace(hips[0], hips[-1], len(hips))) * scale
    travel[:, 0] -= travel[:, 0].mean()
    print(
        "Capture stride",
        (hips[-1, 2] - hips[0, 2]) * scale,
        "metres in",
        times[-1],
        "s",
    )
    world = {}
    channels, samplers = [], []
    time_id = attr(times[:, None], "SCALAR", bounds=True)

    def track(i, path, values):
        channels.append(dict(target=dict(node=i, path=path), sampler=len(samplers)))
        values[-1] = values[0]
        samplers.append(
            dict(
                input=time_id,
                output=attr(values, "VEC4" if path == "rotation" else "VEC3"),
            )
        )

    def place(i):
        if i in world:
            return world[i]
        name = nodes[i]["name"]
        mat = np.repeat(rest[i][None], len(frames), axis=0).astype(float)
        if i in parents:
            parent = place(parents[i])
            mat = parent @ (np.linalg.inv(rest[parents[i]]) @ mat)
            if name in mapping:
                mat[:, :3, :3] = (
                    facing
                    @ rotations[mapping[name]][frames]
                    @ correction.get(name, np.eye(3))
                    @ rest[i][:3, :3]
                )
                local = parent[:, :3, :3].transpose(0, 2, 1) @ mat[:, :3, :3]
                track(i, "rotation", Rotation.from_matrix(local).as_quat())
            if name == "pelvis":
                # Pivot at the hip sockets so changing the torso bind
                # calibration leaves both recorded leg paths intact.
                offset = hip - rest[i][:3, 3]
                mat[:, :3, 3] += travel + facing @ rotations["Hips"][frames] @ (
                    offset - correction["pelvis"] @ offset
                )
        world[i] = mat
        return mat

    skinning = np.stack([place(i) for i in skin["joints"]], axis=1) @ inv
    # Expose the neutral arm carriage of the recorded subject for idle.
    for name in ("upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"):
        arm_axes[name] = Rotation.from_matrix(world[ids[name]][:-1, :3, :3]).mean()
    # Ground the clip at export using the skinned soles, not the ankle joint.
    sole = vertices[:, 1] < 0.06
    xyz = np.c_[vertices[sole], np.ones(sole.sum())]
    heights = np.einsum(
        "nvkj,vk,vj->nv", skinning[:, joints[sole], 1, :], weights[sole], xyz
    )
    pelvis = world[ids["pelvis"]][:, :3, 3].copy()
    pelvis[:, 1] -= heights.min(1)
    root = rest[parents[ids["pelvis"]]]
    track(ids["pelvis"], "translation", (pelvis - root[:3, 3]) @ root[:3, :3])
    return dict(name="Walk_Loop", channels=channels, samplers=samplers)
