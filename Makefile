.DEFAULT_GOAL := all
.ONESHELL:
SHELL := /bin/bash

# 색상
BLUE := \033[34m
GREEN := \033[32m
YELLOW := \033[33m
RED := \033[31m
RESET := \033[0m

# Docker 설정
GHCR_IMAGE ?= ghcr.io/opendataloader-project/opendataloader-pdf-cli:latest
LOCAL_IMAGE ?= local-opendataloader-pdf-cli:ready
DOCKERFILE ?= Dockerfile.local-cli
OUTDIR ?=
IMAGE_OUTPUT ?= external
PDF ?=
FORMAT ?=

# positional syntax 지원:
#   make all ../AI_AGENT_ALL.pdf all
#   make re AI_AGENT_ALL markdown
PUBLIC_TARGETS := all re delete download
FIRST_GOAL := $(firstword $(MAKECMDGOALS))
ENTRY_GOAL := $(if $(FIRST_GOAL),$(FIRST_GOAL),all)
CLI_ARG1 := $(word 2,$(MAKECMDGOALS))
CLI_ARG2 := $(word 3,$(MAKECMDGOALS))

ifneq ($(filter $(ENTRY_GOAL),$(PUBLIC_TARGETS)),)
ifneq ($(strip $(CLI_ARG1)),)
ifeq ($(filter $(CLI_ARG1),$(PUBLIC_TARGETS)),)
.PHONY: $(CLI_ARG1)
$(CLI_ARG1):
	@:
endif
endif
ifneq ($(strip $(CLI_ARG2)),)
ifeq ($(filter $(CLI_ARG2),$(PUBLIC_TARGETS)),)
.PHONY: $(CLI_ARG2)
$(CLI_ARG2):
	@:
endif
endif
endif

.PHONY: all re delete download _convert _delete _download

ifeq ($(ENTRY_GOAL),all)
all:
	@MODE=all $(MAKE) --no-print-directory _convert PDF="$(PDF)" FORMAT="$(FORMAT)" CLI_PDF="$(CLI_ARG1)" CLI_FORMAT="$(CLI_ARG2)" OUTDIR="$(OUTDIR)" IMAGE_OUTPUT="$(IMAGE_OUTPUT)"
else
all:
	@:
endif

ifeq ($(ENTRY_GOAL),re)
re:
	@MODE=re $(MAKE) --no-print-directory _convert PDF="$(PDF)" FORMAT="$(FORMAT)" CLI_PDF="$(CLI_ARG1)" CLI_FORMAT="$(CLI_ARG2)" OUTDIR="$(OUTDIR)" IMAGE_OUTPUT="$(IMAGE_OUTPUT)"
else
re:
	@:
endif

ifeq ($(ENTRY_GOAL),delete)
delete:
	@$(MAKE) --no-print-directory _delete PDF="$(PDF)" FORMAT="$(FORMAT)" CLI_PDF="$(CLI_ARG1)" CLI_FORMAT="$(CLI_ARG2)" OUTDIR="$(OUTDIR)"
else
delete:
	@:
endif

ifeq ($(ENTRY_GOAL),download)
download:
	@$(MAKE) --no-print-directory _download
else
download:
	@:
endif

_convert:
	@set -euo pipefail

	print_usage() {
	  echo "사용법:";
	  echo "  make $${mode}";
	  echo "  make $${mode} PDF=../AI_AGENT_ALL.pdf FORMAT=all";
	  echo "  make $${mode} ../AI_AGENT_ALL.pdf all";
	  echo "";
	  echo "형식 선택:";
	  echo "  html";
	  echo "  markdown";
	  echo "  all";
	}

	normalize_format() {
	  local raw="$${1:-}";
	  raw="$${raw,,}";
	  raw="$${raw// /}";
	  case "$$raw" in
	    html)
	      echo "html"
	      ;;
	    markdown|md)
	      echo "markdown"
	      ;;
	    all|html,markdown|markdown,html)
	      echo "all"
	      ;;
	    *)
	      return 1
	      ;;
	  esac
	}

	format_to_cli() {
	  case "$${1}" in
	    html)
	      echo "html"
	      ;;
	    markdown)
	      echo "markdown"
	      ;;
	    all)
	      echo "markdown,html"
	      ;;
	  esac
	}

	resolve_pdf() {
	  local raw="$${1:-}";
	  local with_ext="$$raw";
	  local candidate="";
	  local dir="";
	  local base="";
	  local -a candidates=();

	  if [[ "$$raw" != *.pdf ]]; then
	    with_ext="$$raw.pdf";
	  fi

	  candidates+=("$$raw" "$$with_ext");

	  if [[ "$$raw" != /* ]]; then
	    candidates+=("./$$raw" "./$$with_ext" "../$$raw" "../$$with_ext");
	  fi

	  for candidate in "$${candidates[@]}"; do
	    if [ -f "$$candidate" ]; then
	      dir="$$(cd "$$(dirname "$$candidate")" && pwd -P)";
	      base="$$(basename "$$candidate")";
	      printf '%s/%s\n' "$$dir" "$$base";
	      return 0;
	    fi
	  done

	  return 1;
	}

	ensure_image() {
	  $(MAKE) --no-print-directory _download;
	}

	mode="$${MODE:-all}";
	pdf_input="$${PDF:-$${CLI_PDF:-}}";
	format_input="$${FORMAT:-$${CLI_FORMAT:-}}";
	outdir_input="$${OUTDIR:-}";

	if [ -z "$$pdf_input" ] || [ -z "$$format_input" ]; then
	  print_usage;
	fi

	if [ -z "$$pdf_input" ]; then
	  read -r -p "pdf 파일제목 입력1: " pdf_input;
	fi

	if [ -z "$$format_input" ]; then
	  read -r -p "변경할 파일(ex) html, markdown, 혹은 all: " format_input;
	fi

	format_norm="$$(normalize_format "$$format_input")" || {
	  echo "ERROR: 형식은 html, markdown, all 중 하나여야 합니다.";
	  exit 1;
	};

	pdf_abs="$$(resolve_pdf "$$pdf_input")" || {
	  echo "ERROR: PDF 파일을 찾을 수 없습니다: $$pdf_input";
	  exit 1;
	};

	pdf_dir="$$(cd "$$(dirname "$$pdf_abs")" && pwd -P)";
	pdf_name="$$(basename "$$pdf_abs")";
	base_name="$${pdf_name%.pdf}";
	cli_formats="$$(format_to_cli "$$format_norm")";

	if [ -n "$$outdir_input" ]; then
	  mkdir -p "$$outdir_input";
	  outdir_abs="$$(cd "$$(dirname "$$outdir_input")" && pwd -P)/$$(basename "$$outdir_input")";
	else
	  outdir_abs="$$pdf_dir";
	fi

	run_input="$$pdf_abs";
	temp_dir="";
	final_base="$$base_name";

	if [ "$$mode" = "re" ]; then
	  has_existing=0;
	  case "$$format_norm" in
	    html)
	      [ -e "$$outdir_abs/$$base_name.html" ] && has_existing=1
	      ;;
	    markdown)
	      [ -e "$$outdir_abs/$$base_name.md" ] && has_existing=1
	      ;;
	    all)
	      if [ -e "$$outdir_abs/$$base_name.md" ] || [ -e "$$outdir_abs/$$base_name.html" ]; then
	        has_existing=1;
	      fi
	      ;;
	  esac

	  if [ "$$has_existing" -eq 1 ]; then
	    timestamp="$$(date +%Y%m%d_%H%M%S)";
	    final_base="$${base_name}_$${timestamp}";
	    temp_dir="$$(mktemp -d)";
	    cp "$$pdf_abs" "$$temp_dir/$$final_base.pdf";
	    run_input="$$temp_dir/$$final_base.pdf";
	    echo "INFO: 기존 결과물이 있어 새 이름으로 생성합니다: $$final_base";
	  fi
	fi

	ensure_image;

	run_dir="$$(cd "$$(dirname "$$run_input")" && pwd -P)";
	run_name="$$(basename "$$run_input")";

	echo "입력 PDF: $$pdf_abs";
	echo "출력 형식: $$format_norm";
	echo "출력 폴더: $$outdir_abs";
	echo "사용 이미지: $(LOCAL_IMAGE)";

	docker run --rm \
	  --user "$$(id -u):$$(id -g)" \
	  -v "$$run_dir":/input \
	  -v "$$outdir_abs":/output \
	  "$(LOCAL_IMAGE)" \
	  "/input/$$run_name" \
	  -o /output \
	  -f "$$cli_formats" \
	  --image-output "$(IMAGE_OUTPUT)";

	if [ -n "$$temp_dir" ]; then
	  rm -rf "$$temp_dir";
	fi

	echo "완료되었습니다.";
	case "$$format_norm" in
	  html)
	    echo "  - $$outdir_abs/$$final_base.html"
	    ;;
	  markdown)
	    echo "  - $$outdir_abs/$$final_base.md"
	    ;;
	  all)
	    echo "  - $$outdir_abs/$$final_base.md";
	    echo "  - $$outdir_abs/$$final_base.html"
	    ;;
	esac

_delete:
	@set -euo pipefail

	print_usage() {
	  echo "사용법:";
	  echo "  make delete";
	  echo "  make delete PDF=../AI_AGENT_ALL.pdf FORMAT=all";
	  echo "  make delete ../AI_AGENT_ALL.pdf all";
	  echo "";
	  echo "형식 선택:";
	  echo "  html";
	  echo "  markdown";
	  echo "  all";
	}

	normalize_format() {
	  local raw="$${1:-}";
	  raw="$${raw,,}";
	  raw="$${raw// /}";
	  case "$$raw" in
	    html)
	      echo "html"
	      ;;
	    markdown|md)
	      echo "markdown"
	      ;;
	    all|html,markdown|markdown,html)
	      echo "all"
	      ;;
	    *)
	      return 1
	      ;;
	  esac
	}

	resolve_pdf() {
	  local raw="$${1:-}";
	  local with_ext="$$raw";
	  local candidate="";
	  local dir="";
	  local base="";
	  local -a candidates=();

	  if [[ "$$raw" != *.pdf ]]; then
	    with_ext="$$raw.pdf";
	  fi

	  candidates+=("$$raw" "$$with_ext");

	  if [[ "$$raw" != /* ]]; then
	    candidates+=("./$$raw" "./$$with_ext" "../$$raw" "../$$with_ext");
	  fi

	  for candidate in "$${candidates[@]}"; do
	    if [ -f "$$candidate" ]; then
	      dir="$$(cd "$$(dirname "$$candidate")" && pwd -P)";
	      base="$$(basename "$$candidate")";
	      printf '%s/%s\n' "$$dir" "$$base";
	      return 0;
	    fi
	  done

	  return 1;
	}

	pdf_input="$${PDF:-$${CLI_PDF:-}}";
	format_input="$${FORMAT:-$${CLI_FORMAT:-}}";
	outdir_input="$${OUTDIR:-}";

	if [ -z "$$pdf_input" ] || [ -z "$$format_input" ]; then
	  print_usage;
	fi

	if [ -z "$$pdf_input" ]; then
	  read -r -p "pdf 파일제목 입력1: " pdf_input;
	fi

	if [ -z "$$format_input" ]; then
	  read -r -p "삭제할 파일(ex) html, markdown, 혹은 all: " format_input;
	fi

	format_norm="$$(normalize_format "$$format_input")" || {
	  echo "ERROR: 형식은 html, markdown, all 중 하나여야 합니다.";
	  exit 1;
	};

	pdf_abs="$$(resolve_pdf "$$pdf_input")" || {
	  echo "ERROR: PDF 파일을 찾을 수 없습니다: $$pdf_input";
	  exit 1;
	};

	pdf_dir="$$(cd "$$(dirname "$$pdf_abs")" && pwd -P)";
	base_name="$$(basename "$$pdf_abs" .pdf)";

	if [ -n "$$outdir_input" ]; then
	  outdir_abs="$$(cd "$$(dirname "$$outdir_input")" && pwd -P)/$$(basename "$$outdir_input")";
	else
	  outdir_abs="$$pdf_dir";
	fi

	shopt -s nullglob;
	declare -a patterns=();
	declare -a matches=();

	if [ "$$format_norm" = "html" ] || [ "$$format_norm" = "all" ]; then
	  patterns+=("$$outdir_abs/$$base_name.html" "$$outdir_abs/$${base_name}_*.html");
	fi

	if [ "$$format_norm" = "markdown" ] || [ "$$format_norm" = "all" ]; then
	  patterns+=("$$outdir_abs/$$base_name.md" "$$outdir_abs/$${base_name}_*.md");
	fi

	patterns+=("$$outdir_abs/$$base_name"_images "$$outdir_abs/$${base_name}_*"_images);

	for pattern in "$${patterns[@]}"; do
	  for match in $$pattern; do
	    [ -e "$$match" ] && matches+=("$$match");
	  done
	done

	if [ "$${#matches[@]}" -eq 0 ]; then
	  echo "삭제할 결과물이 없습니다.";
	  exit 0;
	fi

	echo "삭제 대상:";
	for match in "$${matches[@]}"; do
	  echo "  - $$match";
	done

	read -r -p "정말 삭제하시겠습니까? [y/N]: " confirm;
	if [ "$$confirm" != "y" ] && [ "$$confirm" != "Y" ]; then
	  echo "취소되었습니다.";
	  exit 0;
	fi

	rm -rf "$${matches[@]}";
	echo "삭제가 완료되었습니다.";

_download:
	@set -euo pipefail
	@command -v docker >/dev/null || { echo "ERROR: docker가 설치되어 있지 않습니다."; exit 1; }
	@echo "준비 중: 공식 GHCR 이미지를 먼저 확인합니다..."
	@if docker pull "$(GHCR_IMAGE)" >/dev/null 2>&1; then \
	  docker tag "$(GHCR_IMAGE)" "$(LOCAL_IMAGE)"; \
	  echo "완료: 공식 GHCR 이미지를 사용할 수 있습니다."; \
	  echo "  - pulled : $(GHCR_IMAGE)"; \
	  echo "  - tagged : $(LOCAL_IMAGE)"; \
	elif docker image inspect "$(LOCAL_IMAGE)" >/dev/null 2>&1; then \
	  echo "안내: GHCR pull은 실패했지만 기존 준비 이미지가 있어 그대로 사용합니다."; \
	  echo "  - image : $(LOCAL_IMAGE)"; \
	else \
	  echo "안내: GHCR pull이 실패해서 로컬 Docker 빌드를 진행합니다."; \
	  docker build -f "$(DOCKERFILE)" -t "$(LOCAL_IMAGE)" .; \
	  echo "완료: 로컬 빌드 이미지 준비가 끝났습니다."; \
	  echo "  - built : $(LOCAL_IMAGE)"; \
	fi
