# Third-party notices

@kama/audio is licensed MIT OR Apache-2.0 (`LICENSE-MIT`, `LICENSE-APACHE` at the repository's root). This file holds
the notices of other people's code that a program built on the package contains, which travel with every copy of that
program.

## WebKit's dynamics compressor kernel

`audio::DynamicsCompressorNode`'s kernel, `src/graph/compressor.kama`, is derived from WebKit's
`DynamicsCompressorKernel` as Chromium carries it, `third_party/blink/renderer/platform/audio/dynamics_compressor.cc`
(AGENTS.audio.md decision 130). The engine's render carries it whatever nodes a program makes, so every program built
on the package contains it, natively and on the web. The text below is the notice that file carries, copied verbatim.

```
Copyright (C) 2011 Google Inc. All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

1.  Redistributions of source code must retain the above copyright
    notice, this list of conditions and the following disclaimer.
2.  Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in the
    documentation and/or other materials provided with the distribution.
3.  Neither the name of Apple Computer, Inc. ("Apple") nor the names of
    its contributors may be used to endorse or promote products derived
    from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY APPLE AND ITS CONTRIBUTORS "AS IS" AND ANY
EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL APPLE OR ITS CONTRIBUTORS BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

## miniaudio, which asks for no notice

The native device is miniaudio 0.11.26 (`third_party/miniaudio`, its `VENDORED` naming the release and its hash),
compiled into every native program on the package. Its `LICENSE` offers it under the public domain (the Unlicense) or
MIT No Attribution, at the user's choice, and neither asks a copy to carry a notice. The web build compiles none of it.
