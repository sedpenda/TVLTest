CXX ?= g++
CXXFLAGS ?= -O3 -std=c++17
SDL_CFLAGS := $(shell sdl2-config --cflags)
SDL_LIBS := $(shell sdl2-config --libs)

all: tvltest

tvltest: tvltest.cpp
	$(CXX) $(CXXFLAGS) tvltest.cpp $(SDL_CFLAGS) $(SDL_LIBS) -o tvltest

clean:
	rm -f tvltest
