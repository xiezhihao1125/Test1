using System;
using System.Diagnostics;
using System.IO;
using UnityEditor;
using UnityEngine;

public class ConfigGenWindow : EditorWindow
{
    private const string BatchScriptPrefsKey = "ScriptPath";

    private string _dataTablePath;
    private string _bathScriptPath;

    [MenuItem("Tools/Config Gen Window")]
    public static void ShowWindow()
    {
        var window = GetWindow<ConfigGenWindow>("Config Gen");
        window.minSize = new Vector2(800, 100);
        window.Show();
    }

    private void OnEnable()
    {
        _bathScriptPath = EditorPrefs.GetString(BatchScriptPrefsKey);
        if (File.Exists(_bathScriptPath))
        {
            UpdateScriptPath(_bathScriptPath);
        }
        else
        {
            _bathScriptPath = null;
            _dataTablePath = null;
        }
    }

    private void OnGUI()
    {
        GUILayout.Space(5);
        EditorGUILayout.BeginHorizontal();
        {
            EditorGUILayout.LabelField("使用Luban生成数据或代码文件", EditorStyles.boldLabel);
            if (GUILayout.Button("安装.Net SDK", GUILayout.Width(100)))
            {
                Application.OpenURL("https://dotnet.microsoft.com/zh-cn/download/dotnet/8.0");
            }

            if (GUILayout.Button("定位脚本文件", GUILayout.Width(100)))
            {
                SelectScriptFile();
            }
        }
        EditorGUILayout.EndHorizontal();

        EditorGUI.BeginDisabledGroup(_bathScriptPath == null);
        {
            EditorGUILayout.BeginHorizontal();
            {
                _dataTablePath = EditorGUILayout.TextField("配置表文件夹：", _dataTablePath);
                if (GUILayout.Button("去编辑", GUILayout.Width(100)))
                {
                    EditorUtility.RevealInFinder(_dataTablePath);
                }
            }
            EditorGUILayout.EndHorizontal();

            EditorGUILayout.BeginHorizontal();
            {
                _bathScriptPath = EditorGUILayout.TextField("批处理脚本文件：", _bathScriptPath);
                if (GUILayout.Button("执行", GUILayout.Width(100)))
                {
                    ExecuteScript(_bathScriptPath);
                }

                if (GUILayout.Button("去编辑", GUILayout.Width(100)))
                {
                    EditorUtility.RevealInFinder(_bathScriptPath);
                }
            }
            EditorGUILayout.EndHorizontal();
        }
        EditorGUI.EndDisabledGroup();
    }

    private void UpdateScriptPath(string path)
    {
        _bathScriptPath = path;
        _dataTablePath = Path.Combine(Path.GetDirectoryName(path) ?? "", "Datas");
    }

    private void SelectScriptFile()
    {
#if UNITY_EDITOR_WIN
        string title = "选择 BAT 脚本";
        string extension = "bat";
#else
        string title = "选择 SH 脚本";
        string extension = "sh";
#endif

        string selectedPath = EditorUtility.OpenFilePanel(title, string.IsNullOrEmpty(_bathScriptPath) ? Application.dataPath : Path.GetDirectoryName(_bathScriptPath), extension);
        if (!string.IsNullOrEmpty(selectedPath) && File.Exists(selectedPath))
        {
            UpdateScriptPath(selectedPath);
            EditorPrefs.SetString(BatchScriptPrefsKey, _bathScriptPath);
        }
    }

    private static void ExecuteScript(string path)
    {
        try
        {
            if (!File.Exists(path))
            {
                EditorUtility.DisplayDialog("错误", "批处理脚本文件文件不存在", "确定");
                return;
            }

#if UNITY_EDITOR_OSX
            if (!MakeScriptExecutable(path))
            {
                return;
            }
#endif

            ProcessStartInfo psi = new ProcessStartInfo()
            {
#if UNITY_EDITOR_WIN
                FileName = "cmd.exe",
                Arguments = $"/C \"{path}\"",
#else
                FileName = "/bin/bash",
                Arguments = $"\"{path}\"",
#endif
                UseShellExecute = false,
                CreateNoWindow = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };

            Process process = new Process { StartInfo = psi };
            process.Start();

            string output = process.StandardOutput.ReadToEnd();
            string error = process.StandardError.ReadToEnd();
            process.WaitForExit();
            process.Dispose();

            if (!string.IsNullOrEmpty(output))
            {
                UnityEngine.Debug.Log($"脚本输出: {output}");
            }

            if (!string.IsNullOrEmpty(error))
            {
                UnityEngine.Debug.LogError($"脚本错误: {error}");
            }

            EditorUtility.DisplayDialog("成功", "批处理文件执行完成", "确定");
        }
        catch (Exception e)
        {
            EditorUtility.DisplayDialog("错误", $"批处理文件执行错误: {e.Message}", "确定");
            UnityEngine.Debug.LogError($"批处理文件执行错误: {e}");
        }
    }

#if UNITY_EDITOR_OSX
    /// <summary>
    /// MacOS未脚本文件添加可执行权限
    /// </summary>
    /// <param name="path">脚本文件路径</param>
    private static bool MakeScriptExecutable(string path)
    {
        try
        {
            ProcessStartInfo psi = new ProcessStartInfo
            {
                FileName = "chmod",
                Arguments = $"+x \"{path}\"",
                UseShellExecute = false,
                CreateNoWindow = true
            };

            Process process = new Process { StartInfo = psi };
            process.Start();
            process.WaitForExit();
            return process.ExitCode == 0;
        }
        catch (Exception e)
        {
            UnityEngine.Debug.LogWarning($"无法设置脚本执行权限: {e.Message}");
            return false;
        }
    }
#endif
}