/* lanceur <trace> <delai s> <executable> : execute le programme, sortie dans <trace>, et ecrit
   "<code> <memoire residente maximale en Ko> <secondes>".  Le lanceur est petit : la memoire relevee
   pour le fils n'est pas plancher par celle d'un gros processus pere (cas d'un lancement depuis Python). */
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <signal.h>
#include <sys/wait.h>
#include <sys/resource.h>
#include <sys/time.h>
static pid_t fils;
static int delai_depasse = 0;
static void alarme(int s) { delai_depasse = 1; kill(fils, SIGKILL); }
int main(int argc, char **argv) {
    struct rusage ru; int st; struct timeval t0, t1; struct rlimit rl = { RLIM_INFINITY, RLIM_INFINITY };
    if (argc < 4) return 2;
    gettimeofday(&t0, 0);
    fils = fork();
    if (fils == 0) {
        int f = open(argv[1], O_WRONLY | O_CREAT | O_TRUNC, 0644);
        dup2(f, 1); dup2(f, 2); close(f);
        setrlimit(RLIMIT_STACK, &rl);
        execv(argv[3], argv + 3); _exit(127);
    }
    signal(SIGALRM, alarme); alarm(atoi(argv[2]));
    wait4(fils, &st, 0, &ru);
    gettimeofday(&t1, 0);
    if (delai_depasse) printf("DELAI"); else if (WIFEXITED(st)) printf("%d", WEXITSTATUS(st)); else printf("SIGNAL_%d", WTERMSIG(st));
    printf(" %ld %.2f\n", ru.ru_maxrss, (t1.tv_sec - t0.tv_sec) + (t1.tv_usec - t0.tv_usec) / 1e6);
    return 0;
}
