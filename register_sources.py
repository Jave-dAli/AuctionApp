#!/usr/bin/env python3
"""Register new source files and the pinned Firebase package without rewriting the project."""

import hashlib
from pathlib import Path

ROOT = Path("/Users/mac/Documents/Auction/AuctionApp")
PBX_PATH = ROOT / "AuctionApp.xcodeproj" / "project.pbxproj"
APP_GROUP = "04B4934030BB481800ACF0DB"
TEST_GROUP = "04B4935130BB481B00ACF0DB"
MAIN_GROUP = "04B4933530BB481700ACF0DB"
APP_SOURCES = "04B4933A30BB481800ACF0DB"
TEST_SOURCES = "04B4934A30BB481B00ACF0DB"
APP_RESOURCES = "04B4933C30BB481800ACF0DB"
APP_FRAMEWORKS = "04B4933B30BB481800ACF0DB"

text = PBX_PATH.read_text()


def uid(seed: str) -> str:
    return hashlib.md5(seed.encode()).hexdigest()[:24].upper()


def insert_before(anchor: str, block: str) -> None:
    global text
    if block.strip() in text:
        return
    index = text.find(anchor)
    if index < 0:
        raise SystemExit(f"Missing anchor: {anchor}")
    text = text[:index] + block + text[index:]


def insert_into_list(header: str, entries: list[str]) -> None:
    global text
    marker = header
    index = text.find(marker)
    if index < 0:
        raise SystemExit(f"Missing list: {header}")
    list_start = text.find("(", index)
    if list_start < 0:
        raise SystemExit(f"Missing paren after {header}")
    prefix = text[: list_start + 1]
    rest = text[list_start + 1 :]
    addition = ""
    for entry in entries:
        if entry not in text:
            addition += "\n\t\t\t\t" + entry + ","
    text = prefix + addition + rest


build_files = []
file_refs = []
groups = []
app_source_ids = []
test_source_ids = []
resource_ids = []
top_level_app_children = []

# directory relative to AuctionApp -> group id
dir_groups = {"": APP_GROUP}
dir_children = {"": []}


def ensure_dir(relative: str) -> str:
    if relative in dir_groups:
        return dir_groups[relative]
    parent, _, name = relative.rpartition("/")
    parent_id = ensure_dir(parent)
    group_id = uid("group:" + relative)
    dir_groups[relative] = group_id
    dir_children.setdefault(relative, [])
    dir_children.setdefault(parent, []).append(f"{group_id} /* {name} */")
    groups.append(
        f"\t\t{group_id} /* {name} */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        f"__CHILDREN_{group_id}__\n"
        f"\t\t\t);\n"
        f"\t\t\tpath = {name};\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};\n"
    )
    return group_id


def add_file(root: Path, relative: str, sources: list[str], group_parent: str) -> None:
    path = root / relative
    name = path.name
    if f"/* {name} */" in text or f"/* {name} */" in "\n".join(file_refs):
        return
    file_id = uid("file:" + str(path.relative_to(ROOT)))
    build_id = uid("build:" + str(path.relative_to(ROOT)))
    file_type = "sourcecode.swift" if path.suffix == ".swift" else "text.plist.xml"
    file_refs.append(
        f"\t\t{file_id} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {file_type}; path = {name}; sourceTree = \"<group>\"; }};"
    )
    if path.suffix == ".swift":
        build_files.append(
            f"\t\t{build_id} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_id} /* {name} */; }};"
        )
        sources.append(f"{build_id} /* {name} in Sources */")
    else:
        build_files.append(
            f"\t\t{build_id} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {file_id} /* {name} */; }};"
        )
        resource_ids.append(f"{build_id} /* {name} in Resources */")
    parent = str(Path(relative).parent)
    if parent == ".":
        parent = ""
    if group_parent == "app":
        ensure_dir(parent)
        dir_children.setdefault(parent, []).append(f"{file_id} /* {name} */")
    else:
        dir_children.setdefault("tests", []).append(f"{file_id} /* {name} */")


app_root = ROOT / "AuctionApp"
for path in sorted(app_root.rglob("*")):
    if not path.is_file():
        continue
    if path.suffix not in {".swift", ".plist"}:
        continue
    if "Preview Content" in path.parts or path.name == "Contents.json":
        continue
    relative = path.relative_to(app_root).as_posix()
    if path.name in {"AuctionAppApp.swift", "ContentView.swift"}:
        continue
    add_file(app_root, relative, app_source_ids, "app")

test_root = ROOT / "AuctionAppTests"
for path in sorted(test_root.glob("*.swift")):
    if path.name == "AuctionAppTests.swift":
        continue
    add_file(test_root, path.name, test_source_ids, "tests")

# Fill group children now that every file has been assigned.
finished_groups = []
for block in groups:
    group_id = block.split(" /* ", 1)[0].strip()
    children = dir_children.get(next(rel for rel, gid in dir_groups.items() if gid == group_id), [])
    child_text = "\n".join(f"\t\t\t\t{child}," for child in children)
    finished_groups.append(block.replace(f"__CHILDREN_{group_id}__", child_text))

top_children = dir_children.get("", [])
insert_into_list(f"{APP_GROUP} /* AuctionApp */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (", top_children)
insert_into_list(f"{TEST_GROUP} /* AuctionAppTests */ = {{\n\t\t\tisa = PBXGroup;\n\t\t\tchildren = (", dir_children.get("tests", []))

if build_files:
    insert_before("/* End PBXBuildFile section */", "\n".join(build_files) + "\n")
if file_refs:
    insert_before("/* End PBXFileReference section */", "\n".join(file_refs) + "\n")
if finished_groups:
    insert_before("/* End PBXGroup section */", "\n".join(finished_groups) + "\n")

insert_into_list(f"{APP_SOURCES} /* Sources */ = {{\n\t\t\tisa = PBXSourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (", app_source_ids)
insert_into_list(f"{TEST_SOURCES} /* Sources */ = {{\n\t\t\tisa = PBXSourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (", test_source_ids)
insert_into_list(f"{APP_RESOURCES} /* Resources */ = {{\n\t\t\tisa = PBXResourcesBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (", resource_ids)

products = ["FirebaseCore", "FirebaseAuth", "FirebaseFirestore", "FirebaseStorage"]
package_id = uid("package:firebase-ios-sdk-10.29.0")
product_ids = {name: uid("product:" + name) for name in products}
framework_ids = {name: uid("framework:" + name) for name in products}

if package_id not in text:
    framework_builds = "\n".join(
        f"\t\t{framework_ids[name]} /* {name} in Frameworks */ = {{isa = PBXBuildFile; productRef = {product_ids[name]} /* {name} */; }};"
        for name in products
    )
    insert_before("/* End PBXBuildFile section */", framework_builds + "\n")
    insert_into_list(
        f"{APP_FRAMEWORKS} /* Frameworks */ = {{\n\t\t\tisa = PBXFrameworksBuildPhase;\n\t\t\tbuildActionMask = 2147483647;\n\t\t\tfiles = (",
        [f"{framework_ids[name]} /* {name} in Frameworks */" for name in products],
    )
    package_block = (
        "\n/* Begin XCRemoteSwiftPackageReference section */\n"
        f"\t\t{package_id} /* XCRemoteSwiftPackageReference \"firebase-ios-sdk\" */ = {{\n"
        "\t\t\tisa = XCRemoteSwiftPackageReference;\n"
        "\t\t\trepositoryURL = \"https://github.com/firebase/firebase-ios-sdk.git\";\n"
        "\t\t\trequirement = {\n"
        "\t\t\t\tkind = exactVersion;\n"
        "\t\t\t\tversion = 10.29.0;\n"
        "\t\t\t};\n"
        "\t\t};\n"
        "/* End XCRemoteSwiftPackageReference section */\n\n"
        "/* Begin XCSwiftPackageProductDependency section */\n"
        + "\n".join(
            f"\t\t{product_ids[name]} /* {name} */ = {{\n"
            f"\t\t\tisa = XCSwiftPackageProductDependency;\n"
            f"\t\t\tpackage = {package_id} /* XCRemoteSwiftPackageReference \"firebase-ios-sdk\" */;\n"
            f"\t\t\tproductName = {name};\n"
            f"\t\t}};"
            for name in products
        )
        + "\n/* End XCSwiftPackageProductDependency section */\n"
    )
    insert_before("\trootObject = ", package_block)
    text = text.replace(
        "\t\t\tmainGroup = 04B4933530BB481700ACF0DB;\n",
        "\t\t\tmainGroup = 04B4933530BB481700ACF0DB;\n"
        "\t\t\tpackageReferences = (\n"
        f"\t\t\t\t{package_id} /* XCRemoteSwiftPackageReference \"firebase-ios-sdk\" */,\n"
        "\t\t\t);\n",
        1,
    )
    text = text.replace(
        "\t\t\tname = AuctionApp;\n\t\t\tproductName = AuctionApp;\n",
        "\t\t\tname = AuctionApp;\n\t\t\tpackageProductDependencies = (\n"
        + "".join(f"\t\t\t\t{product_ids[name]} /* {name} */,\n" for name in products)
        + "\t\t\t);\n\t\t\tproductName = AuctionApp;\n",
        1,
    )

PBX_PATH.write_text(text)
print(f"Registered {len(app_source_ids)} app sources, {len(test_source_ids)} tests, {len(resource_ids)} resources")
