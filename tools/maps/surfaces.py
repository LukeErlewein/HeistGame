"""Writes the building materials (assets/surfaces/*.tres) from the photos in assets/textures.

    python tools/maps/surfaces.py

name: (photo, tint, repeats per meter, metallic). Every photo is from ambientCG (CC0).
Which building uses which one is in SKINS below; kit.py swaps them in.
"""
import os

SURFACES = {
    # Ozmo's Pawn: old, warm, patched up
    "wood_worn": ("WoodFloor041", (.62, .52, .44), .4, 0),
    "wood_parquet": ("WoodFloor070", (.75, .66, .56), .55, 0),
    "wood_ceiling": ("Planks037A", (.42, .37, .32), .4, 0),
    "tiles_check": ("Tiles053", (.62, .66, .52), .5, 0),
    "tiles_green": ("Tiles032", (.55, .62, .45), .7, 0),
    "tiles_hex": ("Tiles071", (.55, .53, .46), .8, 0),
    "wallpaper": ("Wallpaper002C", (.62, .52, .34), .5, 0),
    "plaster_flaking": ("PaintedPlaster018", (.50, .47, .46), .35, 0),
    "brick_painted": ("PaintedBricks002", (.50, .44, .40), .45, 0),
    "concrete_rough": ("Concrete012", (.72, .68, .60), .35, 0),
    # The Last National Bank: stone, dark wood, carpet
    "travertine": ("Travertine009", (.44, .44, .43), .22, 0),
    "travertine_dark": ("Travertine005", (.62, .54, .46), .35, 0),
    "wood_panel": ("WoodFloor064", (.50, .40, .34), .35, 0),
    "wood_chevron": ("WoodFloor052", (.50, .40, .32), .5, 0),
    "carpet_red": ("Carpet015", (.50, .34, .28), .8, 0),
    "carpet_office": ("Carpet004", (.48, .50, .42), .9, 0),
    "terrazzo_grey": ("Terrazzo005", (.50, .50, .46), .5, 0),
    "ceiling_office": ("OfficeCeiling001", (.60, .58, .52), .42, 0),
    "concrete_smooth": ("Concrete031", (.78, .76, .70), .3, 0),
    "stone_blocks": ("Tiles141", (.58, .54, .47), .3, 0),
    "plate_floor": ("DiamondPlate008D", (.62, .62, .60), .6, .8),
    # The Flatline: a mortuary with a sound system
    "tiles_mortuary": ("Tiles133C", (.50, .52, .46), .5, 0),
    "tiles_brick": ("Tiles136A", (.52, .52, .47), .5, 0),
    "tiles_clinic": ("Tiles107", (.55, .57, .52), .5, 0),
    "concrete_club": ("Concrete031", (.62, .66, .58), .45, 0),
    "tiles_glazed": ("Tiles031", (.42, .48, .34), .6, 0),
    "rubber_speckled": ("Rubber001", (1.0, .96, .90), .6, 0),
    "terrazzo_pale": ("Terrazzo001", (.44, .44, .41), .5, 0),
    "metal_mesh": ("SheetMetal001", (.95, .92, .88), 1.5, .7),
    "plate_worn": ("DiamondPlate005D", (.72, .70, .66), .6, .8),
    "brick_mortuary": ("PaintedBricks003", (.62, .52, .48), .45, 0),
}

# Old paint does not shine: these leave the gloss of their photo out.
MATTE = ("plaster_flaking", "wallpaper", "brick_painted", "brick_mortuary")

# What each building is made of. A key is "part:material", or "room:part:material" for one room;
# part is floor, wall, ceiling or any. The shell scripts keep using the general names.
SKINS = {
    "ozmo": {
        "Shop:floor:tiles": "wood_worn", "Gallery:floor:worn_plates": "wood_worn", "ceiling:concrete": "wood_ceiling", 
        "Back:floor:tiles": "tiles_check", "Back:wall:tiles": "tiles_green", "Break:floor:tiles": "tiles_check",
        "Back:floor:concrete_stained": "wood_parquet", "Upper:wall:tiles": "tiles_hex", "Upper:wall:plaster_plain": "wallpaper",
        "Upper:wall:plaster_olive": "plaster_flaking", "Back:wall:plaster_olive": "plaster_flaking",
        "Workshop:wall:brick_grey": "brick_painted", "Workshop:floor:concrete": "concrete_rough",
        "Basement:wall:concrete_stained": "concrete_rough", "Basement:floor:concrete": "concrete_rough",
    },
    "bank": {
        "wall:concrete": "stone_blocks", "wall:concrete_stained": "concrete_smooth", "wall:plaster_rough": "wood_panel", "wall:marble": "travertine",
        "floor:tiles": "terrazzo_grey", "wall:tiles": "travertine_dark", "floor:concrete_stained": "carpet_office", "floor:concrete": "concrete_smooth", "Dock:floor:concrete_stained": "plate_floor", "Below:floor:concrete_stained": "terrazzo_grey", "Below:ceiling:concrete": "concrete_smooth",
        "floor:plaster_plain": "ceiling_office", "Tops:floor:concrete": "concrete", "Offices:floor:panels": "wood_chevron", "Gallery:floor:floor_marble": "carpet_red", "ceiling:concrete": "ceiling_office",
    },
    "club": {
        "wall:brick_grey": "brick_mortuary", "wall:plaster_plain": "concrete_club", "wall:tiles": "tiles_mortuary", "floor:tiles": "terrazzo_pale",
        "Theater:floor:tiles": "rubber_speckled", "Theater:floor:worn_plates": "plate_worn", "wall:panels": "metal_mesh",
        "Toilets:wall:tiles": "tiles_glazed", "floor:concrete": "terrazzo_pale", "Tops:floor:concrete": "concrete", "wall:concrete_stained": "tiles_clinic",
    },
}

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "surfaces")
    for name, (photo, tint, repeat, metal) in SURFACES.items():
        with open(os.path.join(out, name + ".tres"), "w", newline="\n") as f:
            f.write('[gd_resource type="StandardMaterial3D" format=3]\n\n' + "".join(
                '[ext_resource type="Texture2D" path="res://assets/textures/%s/%s.jpg" id="%s"]\n' % (photo, k, k) for k in ("Color", "NormalGL", "Roughness") if k != "Roughness" or name not in MATTE))
            f.write('\n[resource]\nresource_name = "%s"\nalbedo_texture = ExtResource("Color")\nalbedo_color = Color(%g, %g, %g, 1)\n%s' % (name, *tint, "metallic = %g\n" % metal if metal else ""))
            f.write("roughness = 0.88\n" if name in MATTE else 'roughness_texture = ExtResource("Roughness")\n')
            f.write('normal_enabled = true\nnormal_texture = ExtResource("NormalGL")\nuv1_scale = Vector3(%g, %g, %g)\nuv1_triplanar = true\nuv1_world_triplanar = true\n' % ((repeat,) * 3))
