"""What stands in the deep Blackspruce. SPOILERS (deep.py has the ground).

place() is called by build_world.py. Everything a player can come upon there is
in this file. Nothing has a name, a sign or a word on it.
"""
import math

if __package__:
    from . import deep
else:
    import deep


# name, x, n, how wide, how high, turned
CURTAINS = [("CurtainNorth",7345,4848,30.,12.,62),("CurtainMiddle",7378,4124,50.,15.,82),("CurtainSouth",7420,3500,34.,12.,64)]


def place(prop, marker, land):
    # So that whoever falls or opens the ledger is told no more than "The Blackspruce".
    for k,(x,n) in enumerate([(5700,4185),(5975,4260),(6010,3850),(6060,4650),(6290,4230),(6300,3560),(6420,4700),(6560,3700),
                              (6640,4160),(6780,4480),(6880,3860),(6800,3440),(6950,4830),(7000,4100),(7010,3560),(7240,4115),(7240,4775),(7280,3500)]):
        marker("region",x,n,f"RegDeep{k+1}",0,{"region":"blackspruce"})

    def den(name, x, n, kind, variant, many):
        marker("den",x,n,name,0,{"creature":kind,"variant":variant,"count":many})

    # What lives in the Blackspruce comes in as far as the birds sing.
    den("DeepDeer",5862.5,4322.5,"deer","stag: 1, doe: 3",4)
    den("DeepGrouse",5905.5,4262.5,"grouse","wood_grouse",4)
    den("DeepLynx",5872.5,4078.5,"lynx","shade_lynx",1)
    den("DeepBristles",5925.5,4395.5,"bristleback","black_bristleback",2)
    den("DeepWolves",5945.5,4205.5,"wolf","black_wolf",3)

    # The passes, each shut from wall to wall.
    for name,x,n,wide,high,yaw in CURTAINS:
        prop("res://props/deep/curtain.tscn",x,n,yaw,1.0,name,y=land.elevation(x,n)-.3,extras={"width":wide,"high":high})
