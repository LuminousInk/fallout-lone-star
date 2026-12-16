"""UV rectangles shared by the Blender sampler and the texture packer."""
CREW = {
    "Construction_Female_01": "PressStock",
    "Wood_Male_01": "BenchStock",
    "Security_Female_01": "StoresStock",
}
PROFESSIONS = {
    "Security_Female_01": ("mia_smart", "StoresStock"),
    "Construction_Male_07": ("luca_smart", "PorterStock"),
    "Pilot_Male_01": ("luca_smart", "DispatcherStock"),
    "Gardener_Male_01": ("luca_smart", "ClerkStock"),
    "Chef_Female_01": ("mia_smart", "ChefStock"),
    "Military_Female_01": ("mia_smart", "SignalStock"),
    "Fire_Male_02": ("luca_smart", "FireStock"),
    "Wood_Male_01": ("luca_smart", "SorterStock"),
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
        set(), {"hat"}, {"helmet"}, {"opacity"}, {"opacity", "stetoskop"}, {"helmet", "tools"}, {"helmet", "equipment"}, {"helmet", "opacity"}
    ), kinds
    tiles = {"head": (0, 0, 256 if extra else 512),
             "body": (0, 256, 256 if len(extra) == 2 else 512)}
    for kind in extra:
        top = kind in {"helmet", "hat"} or (kind == "opacity" and "helmet" not in extra)
        tiles[kind] = (256, 0 if top else 256, 256)
    return tiles
