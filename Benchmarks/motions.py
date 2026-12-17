"""Generate local motion3 fixtures for the Native comparison tool."""
import json
import sys
from pathlib import Path
from itertools import product

root=Path(sys.argv[1])
root.mkdir(parents=True,exist_ok=True)
cases=[]
for kind,mode,fade,offset in product(range(7),range(3),range(4),[0,0.125]):
    segments=[
        [0,-10,0,0.5,7,0,1,14],
        [0,-10,2,0.5,7,2,1,14],
        [0,-10,3,0.5,7,3,1,14],
        [0,-10,1,0.15,10,0.85,-5,1,14],
        [0,-10,1,0.15,10,0.85,-5,1,14],
        [0,-10,0,0.5,7,2,0.5,6,0,0.75,14],
        [0,-10,1,0,10,1,-5,1,14]
    ][kind]
    curve=dict(Target="Parameter",Id="ParamAngleX",Segments=segments)
    if fade==2:
        curve.update(FadeInTime=0.25, FadeOutTime=0.125)
    events=[dict(Time=t,Value=v) for t,v in [(0,"start"),(.5,"mid"),(.5,"tie"),(1,"end")]]
    curves=[dict(Target="Model",Id="Opacity",Segments=[0,.25,0,1,.75]),curve]
    count=1 if kind in [3,4,6] else 3 if kind==5 else 2
    meta=dict(Duration=1,Fps=8,Loop=mode!=0,AreBeziersRestricted=kind==3,CurveCount=2,TotalSegmentCount=count+1,TotalPointCount=(len(segments)-count)//2+2,UserDataCount=4,TotalUserDataSize=14)
    meta.update(FadeInTime=[0,.375,.5,-1][fade],FadeOutTime=[0,.25,.5,-1][fade])
    motion=dict(Version=3,Meta=meta,Curves=curves,UserData=events)
    name=f'{kind}-{mode}-{fade}-{int(offset*8)}'
    (root/(name+'.motion3.json')).write_text(json.dumps(motion,indent=2))
    times=[0,.00001,.125,.25,.375,.49999,.5,.50001,.625,.75,.875,.99999,1,1.00001,1.0625,1.12499,1.125,1.12501,1.25,1.5,2,2.25,3.55,7.875]
    cases.append(dict(name=name,mode=mode,fadeLoop=fade!=2,offset=offset,times=times))
(root/'cases.json').write_text(json.dumps(cases))
for i,(blend,value) in enumerate([("Add",3),("Multiply",2),("Overwrite",-5),("Add",0)]):
    parameters=[dict(Id="ParamAngleX",Blend=blend,Value=value)] if i<3 else []
    face=dict(Type="Live2D Expression",FadeInTime=.25,FadeOutTime=.125,Parameters=parameters)
    (root/f"face{i}.exp3.json").write_text(json.dumps(face,indent=2))
