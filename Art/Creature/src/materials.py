import bpy
def make():
    out={}
    for n in('metal','pale','steel','dark','cable','hose','skin','hair','tooth'):out[n]=mat(n)
    return out
class G:
    def __init__(s,m):s.t=m.node_tree;s.t.nodes.clear()
    def n(s,ty,inp={},**k):
        x=s.t.nodes.new(ty)
        for a,b in k.items():setattr(x,a,b)
        for a,b in inp.items():
            if isinstance(b,bpy.types.NodeSocket):s.t.links.new(b,x.inputs[a])
            else:x.inputs[a].default_value=b
        return x
    def ramp(s,f,stops):
        r=s.n('ShaderNodeValToRGB',{0:f});e=r.color_ramp.elements
        while len(e)<len(stops):e.new(.5)
        for q,(p,c) in zip(e,stops):q.position=p;q.color=(*c,1) if isinstance(c,tuple) else(c,c,c,1)
        return r.outputs[0]
    def math(s,op,a,b=0.):return s.n('ShaderNodeMath',{0:a,1:b},operation=op).outputs[0]
    def mix(s,f,a,b,mode='MIX'):
        x=s.n('ShaderNodeMix',data_type='RGBA',blend_type=mode)
        for i,v in((0,f),(6,a),(7,b)):
            if isinstance(v,bpy.types.NodeSocket):s.t.links.new(v,x.inputs[i])
            else:x.inputs[i].default_value=v if i==0 else(*v,1)
        return x.outputs[2]
    def noise(s,co,sc,det=6,ro=.6,dist=0.):return s.n('ShaderNodeTexNoise',{'Vector':co,'Scale':sc,'Detail':det,'Roughness':ro,'Distortion':dist}).outputs[0]
def mat(name):
    m=bpy.data.materials.new(name);m.use_nodes=True;g=G(m);co=g.n('ShaderNodeNewGeometry');pos=co.outputs['Position'];nor=co.outputs['Normal']
    out=g.n('ShaderNodeOutputMaterial');bs=g.n('ShaderNodeBsdfPrincipled');g.t.links.new(bs.outputs[0],out.inputs[0])
    def fin(col,rough,metal,bump=None,dist=.02,st=.5,bev=None):
        # AO baked into colour: Roblox has no AO slot
        ao=g.n('ShaderNodeAmbientOcclusion',{'Distance':1.1},samples=8).outputs['AO'];ao=g.ramp(ao,[(.0,.22),(.75,1.)]);col=g.mix(1.,col,ao,'MULTIPLY')
        for k,v in(('Base Color',col),('Roughness',rough),('Metallic',metal)):
            if isinstance(v,bpy.types.NodeSocket):g.t.links.new(v,bs.inputs[k])
            else:bs.inputs[k].default_value=(*v,1) if isinstance(v,tuple) else v
        nn=g.n('ShaderNodeBevel',{'Radius':bev},samples=6).outputs[0] if bev else None
        if bump is not None:
            q={'Height':bump,'Distance':dist,'Strength':st}
            if nn:q['Normal']=nn
            nn=g.n('ShaderNodeBump',q).outputs[0]
        if nn:g.t.links.new(nn,bs.inputs['Normal'])
        return m
    if name in('metal','pale','steel','dark'):
        big=g.noise(pos,1.6,3,.5);fine=g.noise(pos,8.,10,.78,.2);patch=g.math('ADD',g.math('MULTIPLY',big,.42),g.math('MULTIPLY',fine,.58))
        lvl={'metal':.485,'pale':.435,'steel':.50,'dark':.58}[name];mask=g.ramp(patch,[(lvl-.022,0.),(lvl+.03,1.)])
        # exposed edges: bevelled normal deviates from the real one
        bv=g.n('ShaderNodeBevel',{'Radius':.05},samples=8).outputs[0];dt=g.n('ShaderNodeVectorMath',{0:bv,1:nor},operation='DOT_PRODUCT').outputs['Value'];edge=g.ramp(dt,[(.80,1.),(.985,0.)])
        edge=g.math('MULTIPLY',edge,g.ramp(fine,[(.35,.2),(.6,1.)]))
        light={'metal':(.25,.244,.226),'steel':(.17,.166,.158),'pale':(.44,.435,.41),'dark':(.075,.072,.068)}[name];dk={'metal':(.060,.056,.049),'steel':(.035,.033,.031),'pale':(.125,.118,.104),'dark':(.018,.017,.016)}[name]
        base=g.mix(g.noise(pos,3.,5),tuple(c*.72 for c in light),tuple(c*1.25 for c in light));rust=g.mix(g.ramp(g.noise(pos,8.,6,.7),[(.45,0.),(.7,1.)]),dk,(.092,.076,.057) if name!='dark' else(.05,.036,.026))
        col=g.mix(mask,rust,base) if name=='pale' or name=='metal' else g.mix(mask,rust,base)
        col=g.mix(g.math('MULTIPLY',edge,.75),col,(.52,.51,.48) if name!='dark' else(.24,.235,.22))
        col=g.mix(g.ramp(g.noise(pos,14.,8,.8,1.5),[(.60,0.),(.72,.45)]),col,tuple(c*.6 for c in dk))
        rough=g.math('ADD',g.math('MULTIPLY',fine,.35),{'metal':.27,'steel':.25,'pale':.30,'dark':.36}[name])
        h=g.math('ADD',g.math('MULTIPLY',mask,.55),g.math('MULTIPLY',fine,.45));return fin(col,rough,g.math('ADD',g.math('MULTIPLY',mask,.25),.55),h,.022,.7,.045)
    if name=='hose':
        f=g.noise(pos,9.,6,.7);return fin(g.ramp(f,[(.35,(.05,.046,.04)),(.62,(.13,.122,.105)),(.75,(.22,.205,.18))]),g.math('ADD',g.math('MULTIPLY',f,.4),.25),.35,f,.01,.5)
    if name=='cable':
        f=g.noise(pos,9.,6,.7);return fin(g.ramp(f,[(.35,(.014,.0135,.013)),(.62,(.042,.039,.036)),(.75,(.10,.09,.078))]),g.math('ADD',g.math('MULTIPLY',f,.4),.25),.25,f,.008,.5)
    if name=='hair':return fin((.42,.40,.30),.5,0.)
    if name=='tooth':
        f=g.noise(pos,16.,4);return fin(g.ramp(f,[(.3,(.36,.29,.17)),(.65,(.72,.67,.52))]),.32,0.)
    # skin
    at=lambda n:g.n('ShaderNodeAttribute',attribute_name=n).outputs['Fac']
    pt=co.outputs['Pointiness'];b1=g.noise(pos,.9,5,.6);b2=g.noise(pos,5.,9,.75);b3=g.noise(pos,16.,6,.75)
    a=g.mix(g.ramp(b1,[(.35,0.),(.65,1.)]),(.19,.18,.105),(.36,.35,.235))
    a=g.mix(g.ramp(b2,[(.50,0.),(.68,.75)]),a,(.13,.105,.055));a=g.mix(g.ramp(b2,[(.30,.55),(.44,0.)]),a,(.47,.46,.345));a=g.mix(g.ramp(b3,[(.52,0.),(.66,.45)]),a,(.12,.10,.055))
    a=g.mix(g.ramp(pt,[(.505,0.),(.56,.6)]),a,(.60,.585,.46))
    a=g.mix(g.math('MULTIPLY',at('cav'),.86),a,(.058,.045,.024));a=g.mix(g.math('MULTIPLY',at('gum'),.55),a,(.30,.13,.10))
    vor=g.n('ShaderNodeTexVoronoi',{'Vector':pos,'Scale':34.},feature='DISTANCE_TO_EDGE').outputs[0];vr=g.ramp(vor,[(0.,0.),(.16,1.)]);a=g.mix(g.math('MULTIPLY',g.math('SUBTRACT',1.,vr),.22),a,(.10,.085,.05))
    # mouth interior turns to wet dark flesh (attribute painted in build)
    mo=g.n('ShaderNodeAttribute',attribute_name='mouth').outputs['Fac'];a=g.mix(mo,a,(.045,.014,.011));ro=g.mix(mo,(.58,)*3,(.25,)*3)
    h=g.math('ADD',g.math('MULTIPLY',vr,.35),g.math('MULTIPLY',g.noise(pos,22.,6,.7),.6));return fin(a,ro,0.,h,.018,.5)
