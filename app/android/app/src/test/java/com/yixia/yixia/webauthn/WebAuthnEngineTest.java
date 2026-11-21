package com.yixia.yixia.webauthn;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.util.*;

/** Small, dependency-free JVM unit suite. All values are explicitly fictional. */
public final class WebAuthnEngineTest {
    private static int count;
    private static void check(boolean value) { if (!value) throw new AssertionError("case " + (count+1)); count++; }
    private static void rejects(Runnable run) { boolean failed=false;try{run.run();}catch(IllegalArgumentException e){failed=true;}check(failed); }
    @SuppressWarnings("unchecked")
    public static void main(String[] args) throws Exception {
        WebAuthnEngine.Registration a=WebAuthnEngine.register("fictional.example");
        WebAuthnEngine.Registration b=WebAuthnEngine.register("fictional.example");
        check(a.id.length==32 && !Arrays.equals(a.id,b.id));
        check(Arrays.equals(Arrays.copyOf(a.authData,32),WebAuthnEngine.hash("fictional.example".getBytes(StandardCharsets.UTF_8))));
        check(a.authData[32]==0x55 && ByteBuffer.wrap(a.authData,33,4).getInt()==0);
        Map<Object,Object> att=(Map<Object,Object>)decode(ByteBuffer.wrap(a.attestation));
        check("none".equals(att.get("fmt")) && ((Map<?,?>)att.get("attStmt")).isEmpty());
        check(Arrays.equals(a.authData,(byte[])att.get("authData")));
        ByteBuffer raw=ByteBuffer.wrap(a.authData);raw.position(53);
        int length=Short.toUnsignedInt(raw.getShort());byte[] id=new byte[length];raw.get(id);
        check(Arrays.equals(id,a.id));
        Map<Object,Object> cose=(Map<Object,Object>)decode(raw);
        check(cose.get(1L).equals(2L) && cose.get(3L).equals(-7L) && cose.get(-1L).equals(1L));
        check(((byte[])cose.get(-2L)).length==32 && ((byte[])cose.get(-3L)).length==32);
        byte[] auth=WebAuthnEngine.authenticatorData("fictional.example",1,0x1d);
        check(auth[32]==0x1d);
        byte[] hash=WebAuthnEngine.hash("FICTIONAL-client-data".getBytes(StandardCharsets.UTF_8));
        byte[] sig=WebAuthnEngine.sign(a.privateKey,auth,hash);
        check(WebAuthnEngine.verify(a.publicKey,auth,hash,sig));
        hash[0]^=1;check(!WebAuthnEngine.verify(a.publicKey,auth,hash,sig));hash[0]^=1;
        check(!WebAuthnEngine.verify(b.publicKey,auth,hash,sig));
        check(WebAuthnEngine.nextCounter(0)==1 && WebAuthnEngine.nextCounter(0xfffffffeL)==0xffffffffL);
        rejects(()->WebAuthnEngine.nextCounter(0xffffffffL));
        rejects(()->WebAuthnEngine.nextCounter(-1));
        check(ByteBuffer.wrap(WebAuthnEngine.authenticatorData("fictional.example",0xffffffffL,0x1d),33,4).getInt()==-1);
        check(Arrays.equals(a.privateKey,WebAuthnEngine.decode(WebAuthnEngine.encode(a.privateKey))));
        RelyingPartyPolicy policy=new RelyingPartyPolicy("com\nco.uk\ncom.cn\n*.ck\n!www.ck\ngithub.io\n");
        policy.validateWeb("fictional.example","https://login.fictional.example");count++;
        policy.validateWeb("example.co.uk","https://example.co.uk:8443");count++;
        rejects(()->policy.validateWeb("co.uk","https://example.co.uk"));
        rejects(()->policy.validateWeb("github.io","https://fictional.github.io"));
        rejects(()->policy.validateWeb("com.cn","https://fictional.com.cn"));
        rejects(()->policy.validateWeb("fictional.example","https://fictional.example.attacker.example"));
        rejects(()->policy.validateWeb("fictional.example","http://fictional.example"));
        rejects(()->policy.validateWeb("fictional.example","https://user@fictional.example"));
        rejects(()->policy.validateWeb("fictional.example","https://fictional.example/path"));
        rejects(()->policy.validateWeb("fictional.example","https://fictional.example?x"));
        rejects(()->policy.validRp("127.0.0.1"));
        rejects(()->policy.validRp("fictional.example."));
        check(!policy.validRp("test.ck") && policy.validRp("www.ck"));
        check(RelyingPartyPolicy.host("XN--FICTIONAL.example").equals("xn--fictional.example"));
        RelyingPartyPolicy international=new RelyingPartyPolicy("公司.cn\n*.公司.hk\n!注册.公司.hk");
        check(!international.validRp(RelyingPartyPolicy.host("公司.cn")));
        check(!international.validRp(RelyingPartyPolicy.host("任意.公司.hk")));
        check(international.validRp(RelyingPartyPolicy.host("注册.公司.hk")));
        System.out.println("WebAuthn JVM: " + count + " checks passed");
    }
    private static Object decode(ByteBuffer in) {
        int h=Byte.toUnsignedInt(in.get()),major=h>>5,add=h&31;long n=add;
        if(add==24)n=Byte.toUnsignedInt(in.get());else if(add==25)n=Short.toUnsignedInt(in.getShort());else if(add==26)n=Integer.toUnsignedLong(in.getInt());
        if(major==0)return n;if(major==1)return -1-n;
        if(major==2||major==3){byte[] b=new byte[(int)n];in.get(b);return major==2?b:new String(b,StandardCharsets.UTF_8);}
        if(major==5){Map<Object,Object> m=new LinkedHashMap<>();for(int i=0;i<n;i++)m.put(decode(in),decode(in));return m;}
        throw new AssertionError("CBOR");
    }
}
