package com.yixia.yixia.webauthn;

import java.io.ByteArrayOutputStream;
import java.math.BigInteger;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.security.interfaces.ECPublicKey;
import java.security.spec.*;
import java.util.*;

/** Platform-independent ES256 authenticator. No files, Android APIs or key store. */
public final class WebAuthnEngine {
    private WebAuthnEngine() {}
    public static byte[] hash(byte[] bytes) throws GeneralSecurityException {
        return MessageDigest.getInstance("SHA-256").digest(bytes);
    }
    public static String encode(byte[] value) {
        return Base64.getUrlEncoder().withoutPadding().encodeToString(value);
    }
    public static byte[] decode(String value) { return Base64.getUrlDecoder().decode(value); }
    public static final class Registration {
        public final byte[] id, publicKey, privateKey, coseKey, authData, attestation;
        Registration(byte[] id, KeyPair pair, byte[] cose, byte[] auth) {
            this.id = id; publicKey = pair.getPublic().getEncoded();
            privateKey = pair.getPrivate().getEncoded(); coseKey = cose; authData = auth;
            Map<Object,Object> result = new LinkedHashMap<>();
            result.put("fmt", "none"); result.put("attStmt", Collections.emptyMap());
            result.put("authData", auth); attestation = cbor(result);
        }
    }
    public static Registration register(String rpId) throws GeneralSecurityException {
        KeyPairGenerator gen = KeyPairGenerator.getInstance("EC");
        gen.initialize(new ECGenParameterSpec("secp256r1"));
        KeyPair pair = gen.generateKeyPair();
        byte[] id = new byte[32]; new SecureRandom().nextBytes(id);
        ECPublicKey pub = (ECPublicKey) pair.getPublic();
        Map<Object,Object> cose = new LinkedHashMap<>();
        cose.put(1, 2); cose.put(3, -7); cose.put(-1, 1);
        cose.put(-2, coordinate(pub.getW().getAffineX()));
        cose.put(-3, coordinate(pub.getW().getAffineY()));
        byte[] key = cbor(cose);
        // 0x55 = UP + UV + BE + AT; BS is not set during registration.
        byte[] prefix = authenticatorData(rpId, 0, 0x55);
        ByteBuffer auth = ByteBuffer.allocate(prefix.length + 18 + id.length + key.length);
        auth.put(prefix).put(new byte[16]).putShort((short)id.length).put(id).put(key);
        return new Registration(id, pair, key, auth.array());
    }
    private static byte[] coordinate(BigInteger n) {
        byte[] raw = n.toByteArray(), out = new byte[32];
        int len = Math.min(32, raw.length);
        System.arraycopy(raw, raw.length - len, out, 32 - len, len); return out;
    }
    public static byte[] authenticatorData(String rpId, long counter, int flags)
            throws GeneralSecurityException {
        if (counter < 0 || counter > 0xffffffffL) throw new IllegalArgumentException("counter");
        return ByteBuffer.allocate(37).put(hash(rpId.getBytes(StandardCharsets.UTF_8)))
            .put((byte)flags).putInt((int)counter).array();
    }
    public static byte[] sign(byte[] privateKey, byte[] authData, byte[] clientDataHash)
            throws GeneralSecurityException {
        if (clientDataHash.length != 32) throw new IllegalArgumentException("clientDataHash");
        Signature signature = Signature.getInstance("SHA256withECDSA");
        signature.initSign(KeyFactory.getInstance("EC").generatePrivate(new PKCS8EncodedKeySpec(privateKey)));
        signature.update(authData); signature.update(clientDataHash); return signature.sign();
    }
    public static boolean verify(byte[] publicKey, byte[] authData, byte[] clientDataHash, byte[] signed)
            throws GeneralSecurityException {
        Signature sig = Signature.getInstance("SHA256withECDSA");
        sig.initVerify(KeyFactory.getInstance("EC").generatePublic(new X509EncodedKeySpec(publicKey)));
        sig.update(authData); sig.update(clientDataHash); return sig.verify(signed);
    }
    public static long nextCounter(long value) {
        if (value < 0 || value >= 0xffffffffL) throw new IllegalArgumentException("counter");
        return value + 1;
    }
    public static byte[] cbor(Object value) {
        ByteArrayOutputStream out = new ByteArrayOutputStream(); write(out, value); return out.toByteArray();
    }
    private static void head(ByteArrayOutputStream out, int major, long n) {
        if (n < 24) out.write((major << 5) | (int)n);
        else if (n < 256) { out.write((major << 5) | 24); out.write((int)n); }
        else if (n < 65536) { out.write((major << 5) | 25); out.write((int)(n >> 8)); out.write((int)n); }
        else { out.write((major << 5) | 26); for(int i=3;i>=0;i--) out.write((int)(n >> (i*8))); }
    }
    private static void write(ByteArrayOutputStream out, Object v) {
        if (v instanceof Number) { long n=((Number)v).longValue(); head(out,n>=0?0:1,n>=0?n:-1-n); }
        else if (v instanceof byte[]) { byte[] b=(byte[])v; head(out,2,b.length); out.write(b,0,b.length); }
        else if (v instanceof String) { byte[] b=((String)v).getBytes(StandardCharsets.UTF_8); head(out,3,b.length); out.write(b,0,b.length); }
        else if (v instanceof Map) { Map<?,?> m=(Map<?,?>)v; head(out,5,m.size()); for(Map.Entry<?,?> e:m.entrySet()) {write(out,e.getKey());write(out,e.getValue());} }
        else throw new IllegalArgumentException("CBOR type");
    }
}
