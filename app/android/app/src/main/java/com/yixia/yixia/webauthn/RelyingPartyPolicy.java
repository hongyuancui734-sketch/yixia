package com.yixia.yixia.webauthn;

import java.net.IDN;
import java.net.URI;
import java.util.*;

/** RP validation against a bundled public suffix list, including wildcard/exception rules. */
public final class RelyingPartyPolicy {
    private final Set<String> rules = new HashSet<>();
    public RelyingPartyPolicy(String psl) {
        for (String line : psl.split("\\R")) {
            String s=line.trim();
            if (s.isEmpty() || s.startsWith("//")) continue;
            String prefix=s.startsWith("!") ? "!" : s.startsWith("*.") ? "*." : "";
            rules.add(prefix + host(s.substring(prefix.length())));
        }
    }
    public static String host(String raw) {
        if (!raw.equals(raw.trim()) || raw.endsWith(".") || raw.contains(":") || raw.contains("/"))
            throw new IllegalArgumentException("host");
        String h=IDN.toASCII(raw, IDN.USE_STD3_ASCII_RULES).toLowerCase(Locale.ROOT);
        if (h.isEmpty() || h.length()>253 || h.matches("[0-9.]+")) throw new IllegalArgumentException("host");
        return h;
    }
    public boolean validRp(String rp) {
        String h=host(rp); if (!h.equals(rp)) return false;
        String[] p=h.split("\\."); int suffix=1;
        for(int i=0;i<p.length;i++) {
            String part=String.join(".",Arrays.copyOfRange(p,i,p.length));
            if(rules.contains("!"+part)) {suffix=p.length-i-1;break;}
            if(rules.contains(part)) suffix=Math.max(suffix,p.length-i);
            if(i>0 && rules.contains("*."+part)) suffix=Math.max(suffix,p.length-i+1);
        }
        return p.length>suffix;
    }
    public void validateWeb(String rp, String origin) {
        if (!validRp(rp)) throw new IllegalArgumentException("rpId");
        URI u=URI.create(origin);
        if (!"https".equals(u.getScheme()) || u.getHost()==null || u.getRawUserInfo()!=null ||
            u.getRawQuery()!=null || u.getRawFragment()!=null ||
            (u.getRawPath()!=null && !u.getRawPath().isEmpty())) throw new IllegalArgumentException("origin");
        String h=host(u.getHost());
        if (!h.equals(rp) && !h.endsWith("."+rp)) throw new IllegalArgumentException("rpId");
    }
}
