#!/bin/bash
# A single worker keeps the tests sequential; the xUnit report requires the --parallel option.
swift build --build-tests && swift test --enable-code-coverage --parallel --num-workers 1 --xunit-output tests.xml
bin_path=$(swift build --show-bin-path)
report_line=$(llvm-cov report "$bin_path/AsposeWordsCloudTests.so" -instr-profile="$bin_path/codecov/default.profdata" | grep "Sources/AsposeWordsCloud/Api/WordsAPI.swift *")
IFS=' ' read -ra report_splited <<< "$report_line"
code_coverage=${report_splited[6]}
echo "Words API code coverage: $code_coverage"