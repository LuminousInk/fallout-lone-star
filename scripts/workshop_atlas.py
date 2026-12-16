"""UV rectangles shared by the Blender sampler and the texture packer."""
PROFESSIONS = {
    "Pilot_Female_01": ("mia_smart", "PilotStock"),
    "Construction_Female_01": ("mia_smart", "OperatorStock"),
    "Medical_Female_02": ("mia_smart", "MedicStock"),
    "Delivery_Male_01": ("luca_smart", "CourierStock"),
    "Construction_Male_04": ("luca_smart", "MechanicStock"),
}


def layout(names):
    kinds = {name.split("_")[-1] for name in names}
    extra = kinds - {"head", "body"}
    assert {"head", "body"} <= kinds and extra in (
        set(), {"hat"}, {"helmet"}, {"opacity"}, {"opacity", "stetoskop"}, {"helmet", "tools"}
    ), kinds
    tiles = {"head": (0, 0, 256 if extra else 512),
             "body": (0, 256, 256 if len(extra) == 2 else 512)}
    for kind in extra:
        tiles[kind] = (256, 0 if kind in {"opacity", "helmet", "hat"} else 256, 256)
    return tiles
