// Copyright 2026 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
test "mkdir creates parents and accepts existing directories independently" {
  let root = file_test_path()
  let child = root + "/月🌙"
  let leaf = child + "/leaf"
  let missing = @test.expect_error(() => @fs.mkdir(leaf))
  assert_true(missing is @os_error.OsError(NotFound, ..))
  @test.assert_raise(() => @fs.mkdir(leaf, allow_existing=true))
  assert_false(@fs.path_exists(root))
  let wrapped = "[\{root}//月🌙/./leaf/]"
  @fs.mkdir(wrapped[1:wrapped.length() - 1], recursive=true, permission=0o700)
  defer @fs.remove_dir(root)
  defer @fs.remove_dir(child)
  defer @fs.remove_dir(leaf)
  assert_true(@fs.is_dir(leaf))
  let existing = @test.expect_error(() => @fs.mkdir(leaf))
  assert_true(existing is @os_error.OsError(AlreadyExists, ..))
  @test.assert_raise(() => @fs.mkdir(leaf, recursive=true))
  @fs.mkdir(leaf, allow_existing=true)
  @fs.mkdir(leaf, recursive=true, allow_existing=true)
}

///|
test "mkdir rejects a file as the target or a parent" {
  let file = file_test_path()
  @fs.write_bytes_to_file(file, b"keep")
  defer @fs.remove_file(file)
  for path in [file, file + "/nested/leaf"] {
    @test.assert_raise(() => {
      @fs.mkdir(path, recursive=true, allow_existing=true)
    })
  }
  assert_eq(@fs.read_file_to_bytes(file), b"keep")
}

///|
test "mkdir rejects invalid paths before creating parents" {
  let root = file_test_path()
  let surrogate = "🌙".unsafe_substring(start=0, end=1)
  for path in [root + "\u0000suffix", root + "/" + surrogate] {
    @test.assert_raise(() => @fs.mkdir(path, recursive=true))
  }
  assert_false(@fs.path_exists(root))
}

///|
#cfg(all(target="native", not(platform="windows")))
test "mkdir only accepts a link while it points to a directory" {
  let target = file_test_path()
  let link = target + ".link"
  assert_eq(
    posix_symlink(@encoding.encode(UTF8, target), @encoding.encode(UTF8, link)),
    0,
  )
  defer @fs.remove_file(link)
  @test.assert_raise(() => @fs.mkdir(link, allow_existing=true))
  @fs.mkdir(target)
  defer @fs.remove_dir(target)
  @fs.mkdir(link, allow_existing=true)
}
