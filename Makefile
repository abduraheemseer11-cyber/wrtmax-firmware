.PHONY: validate build clean
validate:
	bash ./scripts/validate.sh
build:
	bash ./scripts/build.sh
clean:
	rm -rf work output scripts/__pycache__
