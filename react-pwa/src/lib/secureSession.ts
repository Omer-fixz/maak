import SecureLS from "secure-ls";

const ls = new SecureLS({ encodingType: "aes", isCompression: false });

const JWT = "maak_jwt";
const UID = "maak_uid";

export const secureSession = {
  save(jwt: string, userId: string) {
    ls.set(JWT, jwt);
    ls.set(UID, userId);
  },
  read(): { jwt?: string; userId?: string } {
    return {
      jwt: ls.get(JWT) as string | undefined,
      userId: ls.get(UID) as string | undefined,
    };
  },
  clear() {
    ls.remove(JWT);
    ls.remove(UID);
  },
};
