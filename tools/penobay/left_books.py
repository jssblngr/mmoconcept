"""SPOILERS. Where the seventeen books of the Reach were put down. The list is
docs/lore.md's, which says why each lies where it does.

Each is props/goods/left_book.tscn and shows its own binding. Nobody walks into one, but a server
has to know where each lies (game/well_read.gd): to move one is to change the land, and the tile
check with it.
"""
import math

if __package__:
    from .landscape import FALLOW
else:
    from landscape import FALLOW


def within(e, n, yaw, size, x, z):
    """Where (x, z) of a building's own plan is, for one that stands at e, n and is turned."""
    c,s = math.cos(math.radians(yaw))*size,math.sin(math.radians(yaw))*size
    return e+x*c+z*s, n-(z*c-x*s)


def place(prop, marker, land):
    def book(which, e, n, yaw, y=None, up=0., size=1., **extras):
        """y is how high it lies, or up is how far over the ground."""
        prop("res://props/goods/left_book.tscn", e, n, yaw, size, "Book"+which.title().replace("_",""),
             land.elevation(e,n)+up if y is None else y, {"book":which,**extras})

    # ------------------------------------------------ the Fallow
    # On the floor by the two who are always asleep there, and by the wall just inside the way in.
    fe,fn = FALLOW[:2]
    book("the_pocket", fe+7.75, fn+9.05, 14, y=8.07)
    book("salmon_over_the_roof", fe-10.7, fn+1.8, -22, y=8.41)
    book("first_peas", fe+6.2, fn-3.4, 62, y=8.20)

    # ------------------------------------------------ Fort Rostock
    # Half under the bed in the third of the open cells; on Oswin's crate; on a table in the hall.
    book("little_sinner", 5489.8-2.3, 4151.4+3.05, 72, y=13.02)
    book("third_survey", 5508.15, 4195.9, 118, up=.45)
    e,n = within(5498,4207,8,1.6,-2.03,1.38)
    book("against_the_grain", e, n, 30, y=13.78)

    # ------------------------------------------------ elsewhere under a roof
    e,n = within(3847.5,6751,6,1.65,1.98,.60)
    book("eleven_for_supper", e, n, -20, y=34.81)
    book("who_came_first", 1424.8, 3986.15, -12, y=3.92+3.2+1.01, storey=1)
    book("requited_bowl", 1061.13, 4285.15, -12, y=32.18+.52)

    # ------------------------------------------------ and under none
    e,n = within(1428.5,3886,12,1.15,-4.75,2.1)
    book("linen_party", e, n, 35, up=.93)                   # a barrel of Vey's, by her washing
    book("herons_bell", 4263.1, 1789.6, 24, y=.65)          # the end of a walk over the lake
    book("halfway_over", 4750., 3852.3, -30, y=.80)         # and it is exactly halfway
    book("first_winter", 1328.1, 3933.1, 60, up=.66)        # Tarn's crate by the pier
    prop("res://props/deep/boots.tscn", 1133.6, 3676.0, 28, 1., "MastersBoots", None, {"walk_through":True,"number":2})
    book("red_sail", 1134.3, 3675.6, -18)
    book("requited_catechism", 6102.7, 9606.9, 20)
    # Of the four that the Requited wrote, one lies with the lamp, one in the sinners' village and
    # two in the deep forest, each further out and colder than the last.
    book("requited_watch", 6323.57, 4289.04, 150)           # where one more would kneel
    book("requited_ascent", 7432.1, 3647.9, 8)              # by the light before the last curtain
