// cache-symbols EXPORTS FRAMEWORK... : the SwiftUI symbols that frameworks of the dyld shared cache use.
//
// dyld_info and nm do not list the imports of a cache image: the cache builder turns them into pointers into a
// shared GOT.  This loads the framework on a Mac and follows what it refers to (the symbolic references of its
// mangled names, its calls and loads through the GOT, its data pointers) and prints each one that is an export of
// SwiftUI.  EXPORTS is the list of Apple's SwiftUI exports, one per line.  Run by cache-symbols.sh.
//
// Written for pearOS (BSD-2-Clause).

#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <mach-o/getsect.h>
#include <mach/mach.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct symbol {
	uintptr_t address;
	char *name;
};
static struct symbol *symbols;
static size_t count;

static int order(const void *a, const void *b) {
	uintptr_t x = ((const struct symbol *)a)->address, y = ((const struct symbol *)b)->address;
	return x < y ? -1 : x > y;
}

static void show(const void *target) {
	struct symbol key = { (uintptr_t)target, NULL };
	struct symbol *found = bsearch(&key, symbols, count, sizeof *symbols, order);
	if (found)
		puts(found->name);
}

// the scan guesses at addresses, so every slot is read through the kernel, which fails instead of faulting
static void *read_slot(const void *at) {
	void *slot = NULL;
	vm_size_t got = 0;
	if (vm_read_overwrite(mach_task_self(), (vm_address_t)at, 8, (vm_address_t)&slot, &got))
		return NULL;
	return slot;
}

static void scan(const struct mach_header_64 *image) {
	static const char *names[] = { "__swift5_typeref", "__swift5_types", "__swift5_proto", "__const" };
	for (int k = 0; k < 4; k++) {
		unsigned long size = 0;
		const uint8_t *p = getsectiondata(image, "__TEXT", names[k], &size);
		for (unsigned long o = 0; p && o + 5 <= size; o++) {
			if (p[o] != 1 && p[o] != 2) // a direct or an indirect symbolic reference
				continue;
			int32_t offset;
			memcpy(&offset, p + o + 1, 4);
			const uint8_t *target = p + o + 1 + offset;
			show(p[o] == 1 ? target : read_slot(target));
		}
	}
	// x86_64 calls and loads through the GOT: ff 15, ff 25 and mov reg,[rip+disp32]
	static const char *code[] = { "__stubs", "__text" };
	for (int k = 0; k < 2; k++) {
		unsigned long size = 0;
		const uint8_t *p = getsectiondata(image, "__TEXT", code[k], &size);
		for (unsigned long o = 0; p && o + 6 <= size; o++) {
			if ((p[o] == 0xff && (p[o + 1] == 0x15 || p[o + 1] == 0x25)) || (p[o] == 0x8b && (p[o + 1] & 0xc7) == 0x05)) {
				int32_t offset;
				memcpy(&offset, p + o + 2, 4);
				show(read_slot(p + o + 6 + offset));
			}
		}
	}
	static const char *data[][2] = { { "__DATA_CONST", "__got" }, { "__DATA_CONST", "__const" }, { "__DATA", "__data" } };
	for (int k = 0; k < 3; k++) {
		unsigned long size = 0;
		const uint8_t *p = getsectiondata(image, data[k][0], data[k][1], &size);
		for (unsigned long o = 0; p && o + 8 <= size; o += 8)
			show(*(void *const *)(p + o));
	}
}

int main(int argc, char **argv) {
	if (argc < 3) {
		fprintf(stderr, "usage: cache-symbols EXPORTS FRAMEWORK-BINARY...\n");
		return 2;
	}
	void *swiftui = dlopen("/System/Library/Frameworks/SwiftUI.framework/SwiftUI", RTLD_NOW);
	FILE *f = fopen(argv[1], "r");
	char line[4096];
	size_t room = 1 << 18;
	symbols = malloc(room * sizeof *symbols);
	while (swiftui && f && count < room && fgets(line, sizeof line, f)) {
		line[strcspn(line, "\n")] = 0;
		void *at = line[0] == '_' ? dlsym(swiftui, line + 1) : NULL;
		if (at)
			symbols[count++] = (struct symbol){ (uintptr_t)at, strdup(line) };
	}
	if (!count) {
		fprintf(stderr, "cache-symbols: no SwiftUI exports read from %s\n", argv[1]);
		return 1;
	}
	qsort(symbols, count, sizeof *symbols, order);
	for (int a = 2; a < argc; a++) {
		if (!dlopen(argv[a], RTLD_NOW)) {
			fprintf(stderr, "%s\n", dlerror());
			return 1;
		}
		for (uint32_t i = 0; i < _dyld_image_count(); i++)
			if (!strcmp(_dyld_get_image_name(i), argv[a]))
				scan((const struct mach_header_64 *)_dyld_get_image_header(i));
	}
	return 0;
}
