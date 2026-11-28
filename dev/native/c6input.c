/* c6input.dll - Camera6DOF (Deliverator): lectura directa de los mandos con DirectInput 8.
 *
 * DCS entrega al mod la lista de cambios de los ejes y a veces pierde la vuelta al centro (ver dev/DISENO_ENTRADA_DIRECTA.md).
 * Esta DLL lee la posicion real de cada eje y de cada boton cuando se le pide. La carga el hook con require('c6input') y deja la
 * tabla global C6Input:
 *
 *   C6Input.version         version de la DLL
 *   C6Input.refresh()       vuelve a enumerar los mandos; devuelve cuantos hay
 *   C6Input.device(i)       { name = "<nombre de instancia> {<GUID de instancia>}" (como lo nombra DCS), product, guid,
 *                             axes = "JOY_X,JOY_Y,...", buttons = n, povs = n }   (nil si no existe)
 *   C6Input.read(i, t)      rellena la tabla t: t[1..8] = ejes en -1..1 (JOY_X, JOY_Y, JOY_Z, JOY_RX, JOY_RY, JOY_RZ, JOY_SLIDER1,
 *                           JOY_SLIDER2; 0 si el mando no lo tiene), t.b[n] = boton n pulsado, t.pov[k] = angulo de la seta k en
 *                           grados o -1. Devuelve true si la lectura es buena
 *   C6Input.foreground()    true si la ventana que esta delante es de este proceso
 *   C6Input.messages()      los avisos acumulados de la DLL (una cadena por aviso), para el log del hook
 *   C6Input.clock()         segundos de un reloj preciso (QueryPerformanceCounter), para medir lo que tarda el mod (debug.timing)
 *
 * No engancha nada de DCS, no crea hilos y no bloquea: cada llamada lee y vuelve. Los mandos se abren en segundo plano y sin
 * exclusividad (DISCL_BACKGROUND | DISCL_NONEXCLUSIVE): no se le quitan a DCS. Cualquier fallo deja el mando como no leido
 * (read devuelve false) y el mod sigue leyendo por DCS.
 *
 * Solo pruebas: con la variable de entorno C6INPUT_FAKE=<archivo> hay ademas un mando de mentira cuyo estado se lee de ese archivo
 * ("x y z rx ry rz s1 s2 botones seta": ejes 0..65535, botones como mascara, seta en centesimas de grado o -1).
 *
 * Compilar: sh dev/native/build.sh (MinGW-w64).
 */
#define WIN32_LEAN_AND_MEAN
#define DIRECTINPUT_VERSION 0x0800
#define INITGUID
#include <windows.h>
#include <dinput.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

#define C6INPUT_VERSION "1"
#define MAX_DEV 16
#define MAX_MSG 32
#define N_AXES 8

/* ------------------------------------------------------------------------- */
/* Lua 5.1: las funciones se buscan en el lua.dll que llama a luaopen_c6input */
/* ------------------------------------------------------------------------- */
typedef struct lua_State lua_State;
typedef int (*lua_CFunction)(lua_State *);
#define LUA_GLOBALSINDEX (-10002)
#define LUA_TTABLE 5
static struct {
	void (*pushcclosure)(lua_State *, lua_CFunction, int);
	void (*setfield)(lua_State *, int, const char *);
	void (*getfield)(lua_State *, int, const char *);
	void (*createtable)(lua_State *, int, int);
	void (*pushnumber)(lua_State *, double);
	void (*pushstring)(lua_State *, const char *);
	void (*pushboolean)(lua_State *, int);
	void (*pushnil)(lua_State *);
	void (*pushvalue)(lua_State *, int);
	double (*tonumber)(lua_State *, int);
	int (*type)(lua_State *, int);
	int (*gettop)(lua_State *);
	void (*settop)(lua_State *, int);
	void (*rawseti)(lua_State *, int, int);
} LA;

static int luaResolve(HMODULE m) {
	if (!m) return 0;
#define R(f, n) { FARPROC fp = GetProcAddress(m, n); if (!fp) { memset(&LA, 0, sizeof(LA)); return 0; } memcpy(&LA.f, &fp, sizeof(fp)); }
	R(pushcclosure, "lua_pushcclosure") R(setfield, "lua_setfield") R(getfield, "lua_getfield") R(createtable, "lua_createtable")
	R(pushnumber, "lua_pushnumber") R(pushstring, "lua_pushstring") R(pushboolean, "lua_pushboolean") R(pushnil, "lua_pushnil")
	R(pushvalue, "lua_pushvalue") R(tonumber, "lua_tonumber") R(type, "lua_type") R(gettop, "lua_gettop") R(settop, "lua_settop")
	R(rawseti, "lua_rawseti")
#undef R
	return 1;
}

/* ------------------------------------------------------------------------- */
/* Estado                                                                      */
/* ------------------------------------------------------------------------- */
typedef struct {
	LPDIRECTINPUTDEVICE8W dev;   /* NULL = el mando de mentira */
	int fake;
	char name[400];              /* como lo nombra DCS: "<instancia> {<GUID>}" (UTF-8) */
	char product[300];
	char guid[40];
	unsigned axes;               /* bit k = tiene el eje k (orden de AXN) */
	int buttons, povs;
	int fails;                   /* lecturas fallidas seguidas */
} Dev;

static const char *AXN[N_AXES] = { "JOY_X", "JOY_Y", "JOY_Z", "JOY_RX", "JOY_RY", "JOY_RZ", "JOY_SLIDER1", "JOY_SLIDER2" };
static LPDIRECTINPUT8W g_di;
static Dev g_dev[MAX_DEV];
static int g_ndev;
static HWND g_hwnd, g_own;
static HINSTANCE g_self;
static char g_msg[MAX_MSG][240];
static int g_nmsg;
static char g_fake[MAX_PATH];
static CRITICAL_SECTION g_cs;

static void note(const char *fmt, ...) {
	if (g_nmsg >= MAX_MSG) return;
	va_list ap; va_start(ap, fmt);
	vsnprintf(g_msg[g_nmsg], sizeof(g_msg[0]), fmt, ap);
	va_end(ap);
	g_nmsg++;
}

static void guidText(const GUID *g, char *out, size_t n) {
	/* como lo escribe DCS: {5720B190-D6AE-11f1-8001-444553540000} (el hook compara sin mayusculas) */
	snprintf(out, n, "%08lX-%04X-%04x-%02x%02x-%02x%02x%02x%02x%02x%02x", (unsigned long)g->Data1, g->Data2, g->Data3,
	         g->Data4[0], g->Data4[1], g->Data4[2], g->Data4[3], g->Data4[4], g->Data4[5], g->Data4[6], g->Data4[7]);
}

static BOOL CALLBACK findWnd(HWND h, LPARAM lp) {
	DWORD pid = 0;
	GetWindowThreadProcessId(h, &pid);
	if (pid == GetCurrentProcessId() && IsWindowVisible(h) && GetWindow(h, GW_OWNER) == NULL) { *(HWND *)lp = h; return FALSE; }
	return TRUE;
}
/* ventana para SetCooperativeLevel: la de DCS; si el proceso no tiene ninguna visible (pruebas), una propia oculta */
static HWND coopWindow(void) {
	HWND h = NULL;
	EnumWindows(findWnd, (LPARAM)&h);
	if (h) return h;
	if (!g_own) g_own = CreateWindowExA(0, "STATIC", "c6input", WS_OVERLAPPED, 0, 0, 0, 0, NULL, NULL, g_self, NULL);
	return g_own;
}

static void releaseAll(void) {
	for (int i = 0; i < g_ndev; i++) {
		if (g_dev[i].dev) { IDirectInputDevice8_Unacquire(g_dev[i].dev); IDirectInputDevice8_Release(g_dev[i].dev); }
	}
	memset(g_dev, 0, sizeof(g_dev));
	g_ndev = 0;
}

static BOOL CALLBACK axisCb(LPCDIDEVICEOBJECTINSTANCEW o, LPVOID ref) {
	Dev *d = (Dev *)ref;
	static int slider;                       /* se pone a 0 antes de cada EnumObjects (d->axes == 0) */
	if (d->axes == 0) slider = 0;
	if (IsEqualGUID(&o->guidType, &GUID_XAxis)) d->axes |= 1u << 0;
	else if (IsEqualGUID(&o->guidType, &GUID_YAxis)) d->axes |= 1u << 1;
	else if (IsEqualGUID(&o->guidType, &GUID_ZAxis)) d->axes |= 1u << 2;
	else if (IsEqualGUID(&o->guidType, &GUID_RxAxis)) d->axes |= 1u << 3;
	else if (IsEqualGUID(&o->guidType, &GUID_RyAxis)) d->axes |= 1u << 4;
	else if (IsEqualGUID(&o->guidType, &GUID_RzAxis)) d->axes |= 1u << 5;
	else if (IsEqualGUID(&o->guidType, &GUID_Slider)) { if (slider < 2) d->axes |= 1u << (6 + slider); slider++; }
	d->axes |= 1u << 31;                     /* marca: ya se ha visto algun eje (para el contador de deslizadores) */
	return DIENUM_CONTINUE;
}

static BOOL CALLBACK devCb(LPCDIDEVICEINSTANCEW di, LPVOID ref) {
	(void)ref;
	if (g_ndev >= MAX_DEV) return DIENUM_STOP;
	Dev *d = &g_dev[g_ndev];
	memset(d, 0, sizeof(*d));
	char inst[300] = "";
	WideCharToMultiByte(CP_UTF8, 0, di->tszInstanceName, -1, inst, sizeof(inst), NULL, NULL);
	WideCharToMultiByte(CP_UTF8, 0, di->tszProductName, -1, d->product, sizeof(d->product), NULL, NULL);
	guidText(&di->guidInstance, d->guid, sizeof(d->guid));
	snprintf(d->name, sizeof(d->name), "%s {%s}", inst, d->guid);
	LPDIRECTINPUTDEVICE8W dev = NULL;
	HRESULT hr = IDirectInput8_CreateDevice(g_di, &di->guidInstance, &dev, NULL);
	if (FAILED(hr) || !dev) { note("no se pudo abrir %s (CreateDevice 0x%08lX)", d->name, (unsigned long)hr); return DIENUM_CONTINUE; }
	hr = IDirectInputDevice8_SetDataFormat(dev, &c_dfDIJoystick2);
	if (SUCCEEDED(hr)) hr = IDirectInputDevice8_SetCooperativeLevel(dev, g_hwnd, DISCL_BACKGROUND | DISCL_NONEXCLUSIVE);
	if (FAILED(hr)) {
		note("no se pudo preparar %s (0x%08lX)", d->name, (unsigned long)hr);
		IDirectInputDevice8_Release(dev);
		return DIENUM_CONTINUE;
	}
	/* todos los ejes de 0 a 65535, sin zona muerta ni saturacion de DirectInput: la zona muerta y la curva son las del mod */
	DIPROPRANGE r; memset(&r, 0, sizeof(r));
	r.diph.dwSize = sizeof(r); r.diph.dwHeaderSize = sizeof(DIPROPHEADER); r.diph.dwHow = DIPH_DEVICE; r.lMin = 0; r.lMax = 65535;
	IDirectInputDevice8_SetProperty(dev, DIPROP_RANGE, &r.diph);
	DIPROPDWORD p; memset(&p, 0, sizeof(p));
	p.diph.dwSize = sizeof(p); p.diph.dwHeaderSize = sizeof(DIPROPHEADER); p.diph.dwHow = DIPH_DEVICE;
	p.dwData = 0; IDirectInputDevice8_SetProperty(dev, DIPROP_DEADZONE, &p.diph);
	p.dwData = 10000; IDirectInputDevice8_SetProperty(dev, DIPROP_SATURATION, &p.diph);
	DIDEVCAPS caps; memset(&caps, 0, sizeof(caps)); caps.dwSize = sizeof(caps);
	if (SUCCEEDED(IDirectInputDevice8_GetCapabilities(dev, &caps))) { d->buttons = (int)caps.dwButtons; d->povs = (int)caps.dwPOVs; }
	if (d->buttons > 128) d->buttons = 128;
	if (d->povs > 4) d->povs = 4;
	d->axes = 0;
	IDirectInputDevice8_EnumObjects(dev, axisCb, d, DIDFT_AXIS);
	d->axes &= 0xFF;
	IDirectInputDevice8_Acquire(dev);
	d->dev = dev;
	g_ndev++;
	return DIENUM_CONTINUE;
}

static int refresh(void) {
	releaseAll();
	g_hwnd = coopWindow();
	if (!g_di) {
		HRESULT hr = DirectInput8Create(g_self, DIRECTINPUT_VERSION, &IID_IDirectInput8W, (void **)&g_di, NULL);
		if (FAILED(hr) || !g_di) { g_di = NULL; note("DirectInput8Create ha fallado (0x%08lX)", (unsigned long)hr); }
	}
	if (g_di) {
		HRESULT hr = IDirectInput8_EnumDevices(g_di, DI8DEVCLASS_GAMECTRL, devCb, NULL, DIEDFL_ATTACHEDONLY);
		if (FAILED(hr)) note("EnumDevices ha fallado (0x%08lX)", (unsigned long)hr);
	}
	if (g_fake[0] && g_ndev < MAX_DEV) {
		Dev *d = &g_dev[g_ndev++];
		memset(d, 0, sizeof(*d));
		d->fake = 1;
		snprintf(d->guid, sizeof(d->guid), "11111111-2222-3333-4444-555555555555");
		snprintf(d->name, sizeof(d->name), "Mando de prueba {%s}", d->guid);
		snprintf(d->product, sizeof(d->product), "Mando de prueba");
		d->axes = 0xFF; d->buttons = 12; d->povs = 1;
	}
	return g_ndev;
}

/* DCS da (valor - 32768) / 32768: el centro (32767) sale -0,00003 y el tope 0,99997 */
static double norm(long raw) {
	if (raw < 0) raw = 0;
	if (raw > 65535) raw = 65535;
	return ((double)raw - 32768.0) / 32768.0;
}

static int readState(Dev *d, DIJOYSTATE2 *st) {
	memset(st, 0, sizeof(*st));
	if (d->fake) {
		FILE *f = fopen(g_fake, "r");
		if (!f) return 0;
		long a[N_AXES] = { 32768, 32768, 32768, 32768, 32768, 32768, 32768, 32768 }, pov = -1;
		unsigned long b = 0;
		int n = fscanf(f, "%ld %ld %ld %ld %ld %ld %ld %ld %lu %ld", &a[0], &a[1], &a[2], &a[3], &a[4], &a[5], &a[6], &a[7], &b, &pov);
		fclose(f);
		if (n < 8) return 0;
		st->lX = a[0]; st->lY = a[1]; st->lZ = a[2]; st->lRx = a[3]; st->lRy = a[4]; st->lRz = a[5];
		st->rglSlider[0] = a[6]; st->rglSlider[1] = a[7];
		for (int i = 0; i < 12; i++) st->rgbButtons[i] = (b >> i) & 1 ? 0x80 : 0;
		st->rgdwPOV[0] = pov < 0 ? 0xFFFFFFFFu : (DWORD)pov;
		return 1;
	}
	if (!d->dev) return 0;
	HRESULT hr = IDirectInputDevice8_Poll(d->dev);
	if (hr == DIERR_INPUTLOST || hr == DIERR_NOTACQUIRED) { IDirectInputDevice8_Acquire(d->dev); IDirectInputDevice8_Poll(d->dev); }
	hr = IDirectInputDevice8_GetDeviceState(d->dev, sizeof(*st), st);
	if (hr == DIERR_INPUTLOST || hr == DIERR_NOTACQUIRED) {
		if (SUCCEEDED(IDirectInputDevice8_Acquire(d->dev))) {
			IDirectInputDevice8_Poll(d->dev);
			hr = IDirectInputDevice8_GetDeviceState(d->dev, sizeof(*st), st);
		}
	}
	if (FAILED(hr)) {
		if (d->fails++ == 0) note("%s: no se puede leer (0x%08lX): desenchufado?", d->name, (unsigned long)hr);
		return 0;
	}
	if (d->fails > 0) { note("%s: se vuelve a leer", d->name); d->fails = 0; }
	return 1;
}

/* ------------------------------------------------------------------------- */
/* API de Lua                                                                  */
/* ------------------------------------------------------------------------- */
static int l_refresh(lua_State *L) {
	EnterCriticalSection(&g_cs);
	int n = refresh();
	LeaveCriticalSection(&g_cs);
	LA.pushnumber(L, n);
	return 1;
}

static Dev *argDev(lua_State *L) {
	int i = (int)LA.tonumber(L, 1);
	if (i < 1 || i > g_ndev) return NULL;
	return &g_dev[i - 1];
}

static int l_device(lua_State *L) {
	EnterCriticalSection(&g_cs);
	Dev *d = argDev(L);
	if (!d) { LeaveCriticalSection(&g_cs); LA.pushnil(L); return 1; }
	char ax[120] = "";
	for (int k = 0; k < N_AXES; k++) if (d->axes & (1u << k)) { if (ax[0]) strcat(ax, ","); strcat(ax, AXN[k]); }
	LA.createtable(L, 0, 6);
	LA.pushstring(L, d->name); LA.setfield(L, -2, "name");
	LA.pushstring(L, d->product); LA.setfield(L, -2, "product");
	LA.pushstring(L, d->guid); LA.setfield(L, -2, "guid");
	LA.pushstring(L, ax); LA.setfield(L, -2, "axes");
	LA.pushnumber(L, d->buttons); LA.setfield(L, -2, "buttons");
	LA.pushnumber(L, d->povs); LA.setfield(L, -2, "povs");
	LeaveCriticalSection(&g_cs);
	return 1;
}

/* deja en la cima la subtabla t[campo] de la tabla del argumento 2 (la crea si falta) */
static void subTable(lua_State *L, const char *field, int n) {
	LA.getfield(L, 2, field);
	if (LA.type(L, -1) != LUA_TTABLE) {
		LA.settop(L, -2);
		LA.createtable(L, n, 0);
		LA.pushvalue(L, -1);
		LA.setfield(L, 2, field);
	}
}

static int l_read(lua_State *L) {
	if (LA.gettop(L) < 2 || LA.type(L, 2) != LUA_TTABLE) { LA.pushboolean(L, 0); return 1; }
	LA.settop(L, 2);
	EnterCriticalSection(&g_cs);
	Dev *d = argDev(L);
	DIJOYSTATE2 st;
	int ok = d ? readState(d, &st) : 0;
	if (!ok) memset(&st, 0, sizeof(st));
	long raw[N_AXES] = { st.lX, st.lY, st.lZ, st.lRx, st.lRy, st.lRz, st.rglSlider[0], st.rglSlider[1] };
	unsigned axes = d ? d->axes : 0;
	int nb = d ? d->buttons : 0, np = d ? d->povs : 0;
	LeaveCriticalSection(&g_cs);
	for (int k = 0; k < N_AXES; k++) {
		LA.pushnumber(L, (ok && (axes & (1u << k))) ? norm(raw[k]) : 0.0);
		LA.rawseti(L, 2, k + 1);
	}
	subTable(L, "b", nb);
	for (int i = 0; i < nb; i++) { LA.pushboolean(L, ok && (st.rgbButtons[i] & 0x80) ? 1 : 0); LA.rawseti(L, -2, i + 1); }
	LA.settop(L, 2);
	subTable(L, "pov", np);
	for (int i = 0; i < np; i++) {
		DWORD p = st.rgdwPOV[i];
		LA.pushnumber(L, (!ok || (p & 0xFFFF) == 0xFFFF) ? -1.0 : (double)p / 100.0);
		LA.rawseti(L, -2, i + 1);
	}
	LA.settop(L, 2);
	LA.pushboolean(L, ok); LA.setfield(L, 2, "ok");
	LA.pushboolean(L, ok);
	return 1;
}

static int l_foreground(lua_State *L) {
	HWND fg = GetForegroundWindow();
	DWORD pid = 0;
	if (fg) GetWindowThreadProcessId(fg, &pid);
	LA.pushboolean(L, fg && pid == GetCurrentProcessId());
	return 1;
}

static int l_clock(lua_State *L) {
	static double inv = 0.0;
	LARGE_INTEGER c;
	if (inv == 0.0) { LARGE_INTEGER f; inv = (QueryPerformanceFrequency(&f) && f.QuadPart > 0) ? 1.0 / (double)f.QuadPart : -1.0; }
	if (inv < 0.0 || !QueryPerformanceCounter(&c)) { LA.pushnil(L); return 1; }
	LA.pushnumber(L, (double)c.QuadPart * inv);
	return 1;
}

static int l_messages(lua_State *L) {
	EnterCriticalSection(&g_cs);
	LA.createtable(L, g_nmsg, 0);
	for (int i = 0; i < g_nmsg; i++) { LA.pushstring(L, g_msg[i]); LA.rawseti(L, -2, i + 1); }
	g_nmsg = 0;
	LeaveCriticalSection(&g_cs);
	return 1;
}

static int luaRegister(lua_State *L, HMODULE m) {
	if (!luaResolve(m)) return 0;
	LA.createtable(L, 0, 8);
	LA.pushcclosure(L, l_refresh, 0); LA.setfield(L, -2, "refresh");
	LA.pushcclosure(L, l_device, 0); LA.setfield(L, -2, "device");
	LA.pushcclosure(L, l_read, 0); LA.setfield(L, -2, "read");
	LA.pushcclosure(L, l_foreground, 0); LA.setfield(L, -2, "foreground");
	LA.pushcclosure(L, l_messages, 0); LA.setfield(L, -2, "messages");
	LA.pushcclosure(L, l_clock, 0); LA.setfield(L, -2, "clock");
	LA.pushstring(L, C6INPUT_VERSION); LA.setfield(L, -2, "version");
	LA.pushvalue(L, -1); LA.setfield(L, LUA_GLOBALSINDEX, "C6Input");
	return 1;
}

__declspec(dllexport) int luaopen_c6input(lua_State *L) {
	HMODULE lm = NULL;
	GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
	                   (LPCWSTR)__builtin_return_address(0), &lm);
	if (!L || !luaRegister(L, lm)) {
		if (!L || !luaRegister(L, GetModuleHandleA("lua.dll"))) return 0;
	}
	GetEnvironmentVariableA("C6INPUT_FAKE", g_fake, sizeof(g_fake));
	return 1;
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD r, LPVOID x) {
	(void)x;
	if (r == DLL_PROCESS_ATTACH) { g_self = h; DisableThreadLibraryCalls(h); InitializeCriticalSection(&g_cs); }
	return TRUE;
}
