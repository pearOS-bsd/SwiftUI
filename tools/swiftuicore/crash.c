#include <dlfcn.h>
#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <sys/ucontext.h>
#include <unistd.h>
#include <stdlib.h>
static void where(const char *n, void *a) {
	Dl_info d = {0};
	dladdr(a, &d);
	fprintf(stderr, "%s %p %s %s+%ld\n", n, a, d.dli_fname ? d.dli_fname : "?", d.dli_sname ? d.dli_sname : "?", (long)((char *)a - (char *)d.dli_saddr));
}
static void h(int s, siginfo_t *i, void *u) {
	ucontext_t *c = u;
	void *f[96]; int n = backtrace(f, 96);
	fprintf(stderr, "CRASH sig %d addr %p\n", s, i->si_addr);
	where("pc", (void *)c->uc_mcontext->__ss.__rip);
	where("sp0", *(void **)c->uc_mcontext->__ss.__rsp);
	backtrace_symbols_fd(f, n, 2); _exit(99);
}
__attribute__((constructor)) static void init(void) {
	struct sigaction a = {0}; a.sa_sigaction = h; a.sa_flags = SA_SIGINFO;
	sigaction(SIGSEGV, &a, 0); sigaction(SIGBUS, &a, 0); sigaction(SIGABRT, &a, 0); sigaction(SIGILL, &a, 0);
}
