BUILD_DIR := build

.PHONY: all build run clean

all: build

# Generate the site
build:
	perl bb.pl

# Generate the site
run:
	perl bb.pl

# Removes build directory
clean:
	rm -rf $(BUILD_DIR)

# Serve the blog locally
serve:
	perl serve.pl

