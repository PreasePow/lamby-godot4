/* Vékony kapocs a Godot és a Bloodban írt számolás között. */
#include <stdlib.h>
#include <string.h>
#include "gdextension_interface.h"
extern void lh_simit(const float *, size_t, const float *, size_t, float *, size_t, unsigned *, size_t, unsigned *, size_t);
static GDExtensionInterfaceStringNameNewWithLatin1Chars nev;
static GDExtensionInterfacePackedVector3ArrayOperatorIndex elem;
static GDExtensionInterfacePackedVector3ArrayOperatorIndexConst celem;
static GDExtensionPtrBuiltInMethod meret, atmeretez;
static GDExtensionPtrConstructor uj, masol;
static GDExtensionPtrDestructor torol;
static GDExtensionTypeFromVariantConstructorFunc bol;
static GDExtensionVariantFromTypeConstructorFunc ba;
static GDExtensionInterfaceClassdbRegisterExtensionClass6 oszt;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod met;
static GDExtensionClassLibraryPtr lib;
typedef struct { void *a, *b; } Tomb; /* PackedVector3Array: 16 bájt */
static void szamol(const void *p, const void *n, Tomb *ki) {
	int64_t db = 0, hiba; meret((void *)p, NULL, &db, 0);
	const void *arg[1] = { &db }; atmeretez(ki, arg, &hiba, 1);
	if (!db) return;
	size_t t = 1; while (t < (size_t)db * 2) t *= 2;
	unsigned *h = malloc(db * 4), *tb = malloc(t * 4);
	lh_simit(celem(p, 0), db * 3, celem(n, 0), db * 3, elem(ki, 0), db * 3, h, db, tb, t);
	free(h); free(tb);
}
static void ptrhiv(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstTypePtr *a, GDExtensionTypePtr r) {
	Tomb ki; uj(&ki, NULL); szamol(a[0], a[1], &ki); torol(r); const void *arg[1] = { &ki }; masol(r, arg); torol(&ki);
}
static void hiv(void *u, GDExtensionClassInstancePtr i, const GDExtensionConstVariantPtr *a, GDExtensionInt db, GDExtensionVariantPtr r, GDExtensionCallError *e) {
	Tomb p, n, ki; bol(&p, (void *)a[0]); bol(&n, (void *)a[1]); uj(&ki, NULL); szamol(&p, &n, &ki); ba(r, &ki); torol(&p); torol(&n); torol(&ki); e->error = GDEXTENSION_CALL_OK;
}
static GDExtensionObjectPtr letrehoz(void *u, GDExtensionBool b) { return NULL; }
static void szabadit(void *u, GDExtensionClassInstancePtr i) {}
static void indul(void *u, GDExtensionInitializationLevel l) {
	if (l != GDEXTENSION_INITIALIZATION_SCENE) return;
	void *o, *sz, *m, *a0, *a1, *ures; nev(&o, "LambyHalo", 0); nev(&sz, "Object", 0); nev(&m, "simit", 0); nev(&a0, "points", 0); nev(&a1, "normals", 0); nev(&ures, "", 0);
	GDExtensionClassCreationInfo6 c; memset(&c, 0, sizeof c); c.is_abstract = 1; c.is_exposed = 1; c.create_instance_func = (void *)letrehoz; c.free_instance_func = szabadit;
	oszt(lib, &o, &sz, &c);
	void *str[2] = { 0, 0 };
	GDExtensionPropertyInfo ar[2] = { { GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY, &a0, &ures, 0, str, 6 }, { GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY, &a1, &ures, 0, str, 6 } }, vissza = { GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY, &ures, &ures, 0, str, 6 };
	GDExtensionClassMethodArgumentMetadata md[2] = { 0, 0 };
	GDExtensionClassMethodInfo i; memset(&i, 0, sizeof i); i.name = &m; i.call_func = hiv; i.ptrcall_func = ptrhiv; i.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | GDEXTENSION_METHOD_FLAG_STATIC; i.has_return_value = 1; i.return_value_info = &vissza; i.argument_count = 2; i.arguments_info = ar; i.arguments_metadata = md;
	met(lib, &o, &i);
}
static void vege(void *u, GDExtensionInitializationLevel l) {}
#define KER(v, n) v = (void *)get(n)
__attribute__((visibility("default"))) GDExtensionBool lamby_indul(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr l, GDExtensionInitialization *r) {
	lib = l; KER(nev, "string_name_new_with_latin1_chars"); KER(elem, "packed_vector3_array_operator_index"); KER(celem, "packed_vector3_array_operator_index_const"); KER(oszt, "classdb_register_extension_class6"); KER(met, "classdb_register_extension_class_method");
	GDExtensionInterfaceVariantGetPtrBuiltinMethod bm; GDExtensionInterfaceVariantGetPtrConstructor kc; GDExtensionInterfaceVariantGetPtrDestructor kd; GDExtensionInterfaceGetVariantToTypeConstructor vt; GDExtensionInterfaceGetVariantFromTypeConstructor vf;
	KER(bm, "variant_get_ptr_builtin_method"); KER(kc, "variant_get_ptr_constructor"); KER(kd, "variant_get_ptr_destructor"); KER(vt, "get_variant_to_type_constructor"); KER(vf, "get_variant_from_type_constructor");
	const GDExtensionVariantType T = GDEXTENSION_VARIANT_TYPE_PACKED_VECTOR3_ARRAY; void *s; nev(&s, "size", 0); meret = bm(T, &s, MERET_HASH); nev(&s, "resize", 0); atmeretez = bm(T, &s, ATM_HASH);
	uj = kc(T, 0); masol = kc(T, 1); torol = kd(T); bol = vt(T); ba = vf(T);
	r->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE; r->initialize = indul; r->deinitialize = vege; return meret && atmeretez;
}
