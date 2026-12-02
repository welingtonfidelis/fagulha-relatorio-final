// Registro da extensão do enxame na Godot.
#include "enxame.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void iniciar_enxame(ModuleInitializationLevel nivel) {
	if (nivel != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	GDREGISTER_CLASS(Enxame);
}

static void encerrar_enxame(ModuleInitializationLevel nivel) {
}

extern "C" {
GDExtensionBool GDE_EXPORT enxame_library_init(GDExtensionInterfaceGetProcAddress p_get_proc_address, const GDExtensionClassLibraryPtr p_library, GDExtensionInitialization *r_initialization) {
	godot::GDExtensionBinding::InitObject init_obj(p_get_proc_address, p_library, r_initialization);
	init_obj.register_initializer(iniciar_enxame);
	init_obj.register_terminator(encerrar_enxame);
	init_obj.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init_obj.init();
}
}
