"""What stands round the Upper Lakes, in east/north metres. SPOILERS (docs/upper-lakes.md).

place(prop, marker, land) is called by build_world.py after places.py and deep_places.py.
The parts are in files of their own: refuge.py is Sinners Refuge, from the gate to the
blanket fence, and upper_marks.py everything else one comes upon. Here are what they share,
the names of the country round them and what lives there (upper_dens.json).
"""
import json
from pathlib import Path

if __package__:
    from . import refuge, upper_marks
else:
    import refuge
    import upper_marks

DENS = Path(__file__).with_name("upper_dens.json")
# names.json regions: the nearest of these says where somebody is.
REGIONS = {
    "notch":[(4690,7545),(4580,7720)],
    "long_carry":[(4540,7980),(4480,8330),(4600,8720),(4900,8965),(5420,9100),(5560,9540)],
    "crosswind":[(4800,8000),(4690,8330),(4800,8620),(5120,8860),(5330,8240),(5640,7960)],
    "bald_downs":[(3750,8300),(4100,8120),(3700,8700),(4150,8500),(4250,8800),(3850,9100),(4150,9330)],
    "lodge_flats":[(5050,9240),(5250,9250),(4800,9380)],
    "jam":[(5378,8800)],
    "mudpool":[(5560,9300),(5960,9190),(5800,8790),(6310,9080),(6260,9400),(5900,9540)],
    "sinners_refuge":[(6110,9640),(6060,9720),(6180,9640),(6110,9570)],
    "kettles":[(5870,9780)],
    "hemlocks":[(5300,9620),(4900,9620),(4500,9620),(5250,9950),(5650,9950),(5900,10050),(5150,10250)],
    "longreach":[(6262,9990),(6080,10180),(5560,10290),(5850,10330),(5280,10420),(6640,10110)],
    "pardon_shore":[(6862,9888),(6640,9600),(7050,10110)],
    "dark_shore":[(6420,9500),(6470,9200),(6450,8900),(6300,8660),(6050,8690),(5750,8600),(5480,8650),(5550,8350),(5700,8150),
                  (6650,9100),(6600,8600)],
    "keg_far_shore":[(5760,7650),(6100,7620),(6430,7400),(6500,7100),(6480,6850),(6250,6620)],
}


def place(prop, marker, land):
    for which,points in REGIONS.items():
        for k,(x,n) in enumerate(points):
            marker("region",x,n,f"RegUpper{which.title().replace('_','')}{k+1}",0,{"region":which})
    refuge.place(prop,marker,land)
    upper_marks.place(prop,marker,land)
    if DENS.exists():
        for name,x,n,kind,variant,many in json.loads(DENS.read_text()):
            marker("den",x,n,name,0,{"creature":kind,"variant":variant,"count":many})
