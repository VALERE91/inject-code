#include "platform.h"

int main() {
    // ANCHOR: init_socket
    SOCKET s = socket(AF_INET, SOCK_STREAM, 0);
    if (!ISVALIDSOCKET(s)) {
        fprintf(stderr, "Socket failed: %d\n", GETSOCKETERRNO());
        return 1;
    }
    // ANCHOR_END: init_socket
    
    return 0;
}