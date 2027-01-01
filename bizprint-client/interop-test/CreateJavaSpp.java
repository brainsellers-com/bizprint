/*
 * Copyright 2024 BrainSellers.com Corporation
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
import java.io.ByteArrayOutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

import com.brainsellers.bizstream.bizprint.CreateEncryptSpp;

/**
 * spp の互換性テスト用に、Java 版サーバーライブラリの配布 jar で spp を作成する。
 */
public class CreateJavaSpp {

    public static void main(String[] args) throws Exception {
        Path dir = Files.createDirectories(Paths.get(args[0]));
        write(dir.resolve("java-password.spp"), "test");
        write(dir.resolve("java-nopassword.spp"), "");
        write(dir.resolve("java-unset.spp"), null);
    }

    private static void write(Path file, String password) throws Exception {
        ByteArrayOutputStream pdf = new ByteArrayOutputStream();
        pdf.write("%PDF-1.4 dummy".getBytes("US-ASCII"));
        CreateEncryptSpp spp = new CreateEncryptSpp();
        if (password != null) {
            spp.setPassword(password);
        }
        Files.write(file, spp.createCompressedSpp("jobName=test", "job", pdf));
    }
}
