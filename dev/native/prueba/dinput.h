#ifndef C6_FAKE_DINPUT_H
#define C6_FAKE_DINPUT_H
typedef void *LPDIRECTINPUT8W, *LPDIRECTINPUTDEVICE8W;
typedef struct { LONG lX, lY, lZ, lRx, lRy, lRz; LONG rglSlider[2]; DWORD rgdwPOV[4]; BYTE rgbButtons[128]; LONG rest[24]; } DIJOYSTATE2;
typedef struct { GUID guidInstance, guidProduct; wchar_t tszInstanceName[260], tszProductName[260]; } DIDEVICEINSTANCEW;
typedef const DIDEVICEINSTANCEW *LPCDIDEVICEINSTANCEW;
typedef struct { GUID guidType; } DIDEVICEOBJECTINSTANCEW;
typedef const DIDEVICEOBJECTINSTANCEW *LPCDIDEVICEOBJECTINSTANCEW;
typedef struct { DWORD dwSize, dwHeaderSize, dwObj, dwHow; } DIPROPHEADER;
typedef struct { DIPROPHEADER diph; LONG lMin, lMax; } DIPROPRANGE;
typedef struct { DIPROPHEADER diph; DWORD dwData; } DIPROPDWORD;
typedef struct { DWORD dwSize, dwButtons, dwPOVs; } DIDEVCAPS;
static const GUID GUID_XAxis = {1}, GUID_YAxis = {2}, GUID_ZAxis = {3}, GUID_RxAxis = {4}, GUID_RyAxis = {5}, GUID_RzAxis = {6}, GUID_Slider = {7}, IID_IDirectInput8W = {8};
static const int c_dfDIJoystick2 = 0;
#define DIENUM_CONTINUE 1
#define DIENUM_STOP 0
#define DIPH_DEVICE 0
#define DIPROP_RANGE 0
#define DIPROP_DEADZONE 0
#define DIPROP_SATURATION 0
#define DIDFT_AXIS 3
#define DI8DEVCLASS_GAMECTRL 4
#define DIEDFL_ATTACHEDONLY 1
#define DISCL_BACKGROUND 8
#define DISCL_NONEXCLUSIVE 2
#define DIERR_INPUTLOST ((HRESULT)-2147024866L)
#define DIERR_NOTACQUIRED ((HRESULT)-2147024884L)
static inline HRESULT DirectInput8Create(HINSTANCE h, DWORD v, const GUID *i, void **o, void *u) { (void)h; (void)v; (void)i; (void)u; *o = NULL; return E_FAIL; }
#define IDirectInput8_CreateDevice(p, g, d, u) ((void)(p), (void)(g), (void)(d), E_FAIL)
#define IDirectInput8_EnumDevices(p, c, cb, r, f) ((void)(p), (void)(cb), E_FAIL)
#define IDirectInputDevice8_Unacquire(d) ((void)(d))
#define IDirectInputDevice8_Release(d) ((void)(d))
#define IDirectInputDevice8_Acquire(d) ((void)(d), E_FAIL)
#define IDirectInputDevice8_Poll(d) ((void)(d), E_FAIL)
#define IDirectInputDevice8_GetDeviceState(d, n, s) ((void)(d), (void)(s), E_FAIL)
#define IDirectInputDevice8_SetDataFormat(d, f) ((void)(d), E_FAIL)
#define IDirectInputDevice8_SetCooperativeLevel(d, h, f) ((void)(d), E_FAIL)
#define IDirectInputDevice8_SetProperty(d, p, h) ((void)(d), (void)(h), E_FAIL)
#define IDirectInputDevice8_GetCapabilities(d, c) ((void)(d), (void)(c), E_FAIL)
#define IDirectInputDevice8_EnumObjects(d, cb, r, f) ((void)(d), (void)(cb), (void)(r), E_FAIL)
#endif
