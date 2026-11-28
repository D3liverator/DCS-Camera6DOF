/* Imitacion minima de windows.h + dinput.h para compilar c6input.c en Linux (dev/tests/t_c6input.py): se prueba todo lo que no es
 * DirectInput (API de Lua, conversion de valores, mando de mentira, avisos). DirectInput8Create falla aqui: sin mandos reales. */
#ifndef C6_FAKE_WINDOWS_H
#define C6_FAKE_WINDOWS_H
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <dlfcn.h>
#include <unistd.h>
typedef void *HMODULE, *HWND, *HINSTANCE, *LPVOID;
typedef uint32_t DWORD; typedef int BOOL; typedef long LONG; typedef intptr_t LPARAM; typedef long HRESULT; typedef unsigned char BYTE;
typedef void (*FARPROC)(void);
typedef const wchar_t *LPCWSTR;
typedef struct { unsigned long Data1; unsigned short Data2, Data3; unsigned char Data4[8]; } GUID;
typedef struct { int x; } CRITICAL_SECTION;
#define MAX_PATH 260
#define TRUE 1
#define FALSE 0
#define CALLBACK
#define WINAPI
#define __declspec(x)
#define CP_UTF8 65001
#define GW_OWNER 4
#define WS_OVERLAPPED 0
#define DLL_PROCESS_ATTACH 1
#define GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS 4
#define GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT 2
#define SUCCEEDED(hr) ((hr) >= 0)
#define FAILED(hr) ((hr) < 0)
#define E_FAIL ((HRESULT)-2147467259L)
static inline FARPROC GetProcAddress(HMODULE m, const char *n) { (void)m; return (FARPROC)dlsym(RTLD_DEFAULT, n); }
static inline BOOL GetModuleHandleExW(DWORD f, LPCWSTR a, HMODULE *m) { (void)f; (void)a; *m = NULL; return 0; }
static inline HMODULE GetModuleHandleA(const char *n) { (void)n; return (HMODULE)1; }
static inline DWORD GetEnvironmentVariableA(const char *n, char *b, DWORD sz) { const char *v = getenv(n); if (!v) { if (sz) b[0] = 0; return 0; } strncpy(b, v, sz - 1); b[sz - 1] = 0; return (DWORD)strlen(b); }
static inline void InitializeCriticalSection(CRITICAL_SECTION *c) { (void)c; }
static inline void EnterCriticalSection(CRITICAL_SECTION *c) { (void)c; }
static inline void LeaveCriticalSection(CRITICAL_SECTION *c) { (void)c; }
static inline void DisableThreadLibraryCalls(HINSTANCE h) { (void)h; }
typedef BOOL (*WNDENUMPROC)(HWND, LPARAM);
static inline BOOL EnumWindows(WNDENUMPROC f, LPARAM l) { (void)f; (void)l; return 1; }
static inline DWORD GetWindowThreadProcessId(HWND h, DWORD *p) { (void)h; if (p) *p = 0; return 0; }
static inline DWORD GetCurrentProcessId(void) { return (DWORD)getpid(); }
static inline BOOL IsWindowVisible(HWND h) { (void)h; return 0; }
static inline HWND GetWindow(HWND h, int c) { (void)h; (void)c; return NULL; }
static inline HWND CreateWindowExA(DWORD a, const char *b, const char *c, DWORD d, int e, int f, int g, int h, HWND i, void *j, HINSTANCE k, void *l) { (void)a; (void)b; (void)c; (void)d; (void)e; (void)f; (void)g; (void)h; (void)i; (void)j; (void)k; (void)l; return (HWND)1; }
static inline HWND GetForegroundWindow(void) { return NULL; }
static inline int WideCharToMultiByte(int cp, DWORD f, const wchar_t *w, int n, char *o, int on, void *a, void *b) { (void)cp; (void)f; (void)w; (void)n; (void)a; (void)b; if (on) o[0] = 0; return 0; }
#include <time.h>
typedef union { int64_t QuadPart; } LARGE_INTEGER;
static inline BOOL QueryPerformanceFrequency(LARGE_INTEGER *f) { f->QuadPart = 1000000000LL; return 1; }
static inline BOOL QueryPerformanceCounter(LARGE_INTEGER *c) { struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts); c->QuadPart = (int64_t)ts.tv_sec * 1000000000LL + ts.tv_nsec; return 1; }
static inline BOOL IsEqualGUID(const GUID *a, const GUID *b) { return memcmp(a, b, sizeof(GUID)) == 0; }
#endif
