// Energy-preserving Oren-Nayar (EON). The two lobes share the directional
// and hemispherical albedo fits for direct lighting and split-sum IBL.
float fon(float mu, float sigma, float a) {
    float c = 1.0 - mu;
    return a * (1 + sigma*c*(0.0571085289 + c*(0.491881867 + c*(-0.332181442 + c*0.0714429953))));
}
float3 eon(float3 rho, float p, float nv, float nl, float vl, bool integrated) {
    rho = saturate(rho);
    float a = rcp(1 + (0.5 - 2/(3*PI))*p);
    float avg = a*(1 + (2.0/3.0 - 28/(15*PI))*p);
    float ev = fon(nv,p,a);
    float3 ms = rho*rho*avg / max(1 - rho*(1-avg), 1e-6);
    if (integrated) return rho*ev + ms*(1-ev);
    float s = vl - nv*nl;
    float st = s > 0 ? s/max(max(nv,nl),1e-6) : s;
    return (rho*a*(1+p*st) + ms*(1-ev)*(1-fon(nl,p,a))/max(1-avg,1e-6))/PI;
}
