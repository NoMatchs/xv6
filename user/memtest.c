#include "kernel/types.h"
#include "kernel/stat.h"
#include "user/user.h"

int 
main(void)
{
  uint64 free_bytes = meminfo();
  printf("Current free memory: %ld bytes\n",free_bytes);
  exit(0);
}
