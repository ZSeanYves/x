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
/// Creates a directory on Native, Wasm or Node.js.
///
/// Set `recursive=true` to create missing parents. Set `allow_existing=true`
/// to accept an existing directory. An existing file is always an error.
/// Checking an existing directory requires permission to read its metadata.
/// On Unix, `permission` applies to each new directory and is filtered by the
/// process umask. Windows ignores `permission`.
/// OS failures raise `@os_error.OsError`. A NUL or unpaired surrogate in the
/// path raises `Failure` before creating any directories.
///
/// ```mbt check
/// test {
///   @fs.mkdir(".", allow_existing=true)
/// }
/// ```
pub fn mkdir(
  path : StringView,
  permission~ : Int32 = 0o755,
  recursive~ : Bool = false,
  allow_existing~ : Bool = false,
) -> Unit raise {
  guard !path.any(c => c == '\u0000' || c.to_int().is_surrogate()) else {
    raise Failure::Failure("mkdir: NUL or unpaired surrogate in path")
  }
  // Try the target first. Only a missing parent requires walking up the path.
  // Retry each child once so a disappearing parent cannot cause an endless loop.
  let pending : Array[String] = []
  for current = path.to_owned(), ascend = recursive {
    mkdir_one(current, permission) catch {
      @os_error.OsError(NotFound, ..) as err if ascend => {
        let parent = @path.Path(current).dirname().to_string()
        guard parent.length() < current.length() else { raise err }
        pending.push(current)
        continue parent, true
      }
      @os_error.OsError(AlreadyExists, ..) as err if allow_existing ||
        !pending.is_empty() => {
        let entry = kind(current) catch { _ => raise err }
        guard entry is Directory else { raise err }
      }
      err => raise err
    }
    guard pending.pop() is Some(next) else { break }
    continue next, false
  }
}

///|
/// Creates missing parents and accepts an existing directory. On Wasm the
/// legacy host operation can do this with write-only filesystem access.
#cfg(any(target="js", target="wasm"))
#deprecated("Use `mkdir(path, permission=0o777, recursive=true, allow_existing=true)` instead.")
pub fn create_dir(path : String) -> Unit raise IOError {
  create_dir_internal(path)
}
