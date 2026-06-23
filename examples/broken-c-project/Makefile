# This Makefile intentionally contains one source that does not exist.
NAME = broken-example

SRCS = main.c \
       src/missing.c

all:
	cc -Iinclude $(SRCS) -o $(NAME)

clean:
	rm -f *.o src/*.o
