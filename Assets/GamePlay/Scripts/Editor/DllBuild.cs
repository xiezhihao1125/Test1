//  打包总入口

using System;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEngine;

public class DllBuild
{
    //加密操作
    [MenuItem("Tools/加密资源检查配置")]
    static void Encrypt()
    {
        string checkAesKey = "validator_check_config";
        string[] paths = new[]
        {
            Application.dataPath + "/../Packages/com.douyin.world/Config/world_validator_check_logic_config.json"

        };

        void EncryptByPath(string preValidatorConfigPath)
        {
            if (File.Exists(preValidatorConfigPath))
            {
                // 读取并加密文件内容
                var text = File.ReadAllText(preValidatorConfigPath);
                var bytes = AesUtil.EncryptBytes(text, checkAesKey);

                // 写入加密文件
                File.WriteAllBytes(preValidatorConfigPath, bytes);
                AssetDatabase.Refresh();
            }
        }

        foreach (var path in paths)
        {
            EncryptByPath(path);
        }
    }
    
    //
    /// <summary>
    /// 移动json文件到工程内
    /// </summary>
    static void MoveFileListToProject()
    {
        string sourcePath = Application.dataPath + "/../../SDKFiles/";
        string targetPath = Application.dataPath + "/../../HamletClient/Packages/com.douyin.common/Config/";
        string[] files = new string[] { "SdkFileList.json" };
        foreach (var file in files)
        {
            FileUtil.ReplaceFile(sourcePath + file, targetPath + file);
        }
    }
}
