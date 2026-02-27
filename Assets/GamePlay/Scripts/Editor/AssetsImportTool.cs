using System.Collections;
using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEngine;

public class AssetsImportTool : Editor
{
    [MenuItem("AssetsImportTool/资产导出配置")]
    static void AssetsImportDouyinScript()
    {
        DouyinScript assetsSystem = AssetDatabase.LoadAssetAtPath<GameObject>("Assets/GamePlay/Prefabs/AssetsSystem.prefab").GetComponent<DouyinScript>();
        if (assetsSystem == null)
        {
            Debug.LogError("未找到AssetsSystem游戏对象");
            return;
        }
        SerializedObject serializedObj = new SerializedObject(assetsSystem);
        SerializedProperty _bindDataProperty = serializedObj.FindProperty("ParaLuaBindingData");
        var allPath = Directory.GetDirectories("Assets/GamePlay/OriginalResources/Aircrafts");
        ItemAssetsImport(allPath, _bindDataProperty, serializedObj, "aircrafts_ResDict", "final.fbx");
        allPath = Directory.GetDirectories("Assets/GamePlay/OriginalResources/Partners");
        ItemAssetsImport(allPath, _bindDataProperty, serializedObj, "partners_ResDict", "final.fbx");
        List<string> allSprites = new List<string>();
        var allPath1 = Directory.GetFileSystemEntries("Assets/GamePlay/UI/Aircraft");
        allSprites.AddRange(allPath1);
        var allPath2 = Directory.GetFileSystemEntries("Assets/GamePlay/UI/Partners");
        allSprites.AddRange(allPath2);
        ItemAssetsImportSprites(allSprites.ToArray(), _bindDataProperty, serializedObj, "spritesResDict_Item");
         allPath  = Directory.GetFileSystemEntries("Assets/GamePlay/UI/Shop/Lottery");
        ItemAssetsImportSprites(allPath, _bindDataProperty, serializedObj, "spritesResDict_Lottery");
        serializedObj.ApplyModifiedProperties();
    }
    public static void ItemAssetsImport(string[] allPath, SerializedProperty _bindDataProperty, SerializedObject serializedObj, string varName, string fileName)
    {
        var property = GetSerializedProperty(_bindDataProperty, (DouyinScript)serializedObj.targetObject, varName, out var objData);
        if (!property.isArray)
        {
            Debug.LogError(varName + " 非数组类型");
            return;
        }
        property.ClearArray();
        foreach (var item in allPath)
        {
            var prefab = AssetDatabase.LoadAssetAtPath<Object>(item + "/" + fileName);
            Debug.Log(item);
            if (prefab)
            {
                var items = item.Split('\\');
                
                if (items.Length > 1)
                {
                    property.arraySize += 1;
                    var lastProperty = property.GetArrayElementAtIndex(property.arraySize - 1);
                    lastProperty.FindPropertyRelative("key").stringValue = items[1];
                    lastProperty.FindPropertyRelative("value").objectReferenceValue = prefab;
                }
                else
                {
                    items = item.Split('/');
                    if (items.Length == 1)
                        return;
                    property.arraySize += 1;
                    var lastProperty = property.GetArrayElementAtIndex(property.arraySize - 1);
                    lastProperty.FindPropertyRelative("key").stringValue = items[items.Length - 1];
                    lastProperty.FindPropertyRelative("value").objectReferenceValue = prefab;
                }

                
               
            }
        }
    }
    public static void ItemAssetsImportSprites(string[] allPath, SerializedProperty _bindDataProperty, SerializedObject serializedObj, string varName)
    {
        var property = GetSerializedProperty(_bindDataProperty, (DouyinScript)serializedObj.targetObject, varName, out var objData);
        if (!property.isArray)
        {
            Debug.LogError(varName + " 非数组类型");
            return;
        }
        property.ClearArray();
        foreach (var item in allPath)
        {
            var assets = AssetDatabase.LoadAssetAtPath<Sprite>(item);
            if (assets)
            {
                var items = item.Split('\\');
                if (items.Length > 1)
                {
                    property.arraySize += 1;
                    var lastProperty = property.GetArrayElementAtIndex(property.arraySize - 1);
                    lastProperty.FindPropertyRelative("key").stringValue = items[1].Split('.')[0];
                    lastProperty.FindPropertyRelative("value").objectReferenceValue = assets;
                }
                else
                {
                    items = item.Split('/');
                    if (items.Length == 1)
                        return;
                    property.arraySize += 1;
                    var lastProperty = property.GetArrayElementAtIndex(property.arraySize - 1);
                    lastProperty.FindPropertyRelative("key").stringValue = items[items.Length - 1].Split('.')[0];
                    lastProperty.FindPropertyRelative("value").objectReferenceValue = assets;
                }
                
                
            }
        }
    }
    public static SerializedProperty GetSerializedProperty(SerializedProperty _bindDataProperty, DouyinScript _monoTarget, string varName, out DouyinLuaDataVar objData)
    {
        for (int i = 0; i < _monoTarget.ParaLuaBindingData.Length; i++)
        {
            var itr = _monoTarget.ParaLuaBindingData[i];
            if (itr.varName == varName)
            {
                objData = itr;
                var property = _bindDataProperty.GetArrayElementAtIndex(i).FindPropertyRelative("Data");
                if (property != null)
                    return property;
                return _bindDataProperty.GetArrayElementAtIndex(i).FindPropertyRelative("eData");
            }
        }
        objData = null;
        return null;
    }
}
