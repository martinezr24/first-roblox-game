"""Access a generic password item without sending secrets through Terminal prompts."""
import ctypes as C

SECURITY = "/System/Library/Frameworks/Security.framework/Security"
CORE = "/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation"
ITEM_NOT_FOUND = -25300


class Keychain:
    def __init__(self, service, account):
        self.service = service.encode("utf-8")
        self.account = account.encode("utf-8")
        self.api = C.CDLL(SECURITY)
        self.core = C.CDLL(CORE)
        pointer = C.c_void_p
        uint = C.c_uint32
        ref = C.POINTER(pointer)
        self.api.SecKeychainFindGenericPassword.argtypes = [
            pointer, uint, C.c_char_p, uint, C.c_char_p, C.POINTER(uint), ref, ref,
        ]
        self.api.SecKeychainAddGenericPassword.argtypes = [
            pointer, uint, C.c_char_p, uint, C.c_char_p, uint, pointer, ref,
        ]
        self.api.SecKeychainItemModifyAttributesAndData.argtypes = [pointer, pointer, uint, pointer]
        self.api.SecKeychainItemFreeContent.argtypes = [pointer, pointer]
        self.core.CFRelease.argtypes = [pointer]
        self.core.CFRelease.restype = None

    def _find(self, length=None, data=None, item=None):
        return self.api.SecKeychainFindGenericPassword(
            None, len(self.service), self.service, len(self.account), self.account,
            C.byref(length) if length is not None else None,
            C.byref(data) if data is not None else None,
            C.byref(item) if item is not None else None,
        )

    def read(self):
        length, data = C.c_uint32(), C.c_void_p()
        status = self._find(length, data)
        if status == ITEM_NOT_FOUND:
            return None
        if status:
            raise RuntimeError(f"Keychain read failed (macOS status {status}).")
        try:
            return C.string_at(data, length.value).decode("utf-8")
        finally:
            self.api.SecKeychainItemFreeContent(None, data)

    def save(self, secret):
        encoded = secret.encode("utf-8")
        buffer = C.create_string_buffer(encoded)
        item = C.c_void_p()
        try:
            status = self._find(item=item)
            if status == ITEM_NOT_FOUND:
                status = self.api.SecKeychainAddGenericPassword(
                    None, len(self.service), self.service, len(self.account),
                    self.account, len(encoded), buffer, None,
                )
            elif status == 0:
                status = self.api.SecKeychainItemModifyAttributesAndData(
                    item, None, len(encoded), buffer,
                )
            if status:
                raise RuntimeError(f"Keychain save failed (macOS status {status}).")
        finally:
            if item.value:
                self.core.CFRelease(item)
            C.memset(buffer, 0, C.sizeof(buffer))
