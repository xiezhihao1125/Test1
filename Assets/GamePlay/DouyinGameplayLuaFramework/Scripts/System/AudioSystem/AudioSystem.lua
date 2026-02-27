---@class AudioSystem 音频系统，负责管理游戏中的背景音乐和音效播放
---@field backgroundMusicMap table<string, UnityEngine.AudioClip> 背景音乐资源映射表
---@field sfxMap table<string, UnityEngine.AudioClip> 音效资源映射表
---@field audioSources table 音频源数组，包含多个UnityEngine.AudioSource对象
---@field backgroundSource UnityEngine.AudioSource 背景音乐音频源
---@field sfxSource UnityEngine.AudioSource 音效音频源
---@field pendingBGMKey string 待播放的背景音乐键名
---@field pendingBGMLoop boolean 待播放背景音乐是否循环播放
AudioSystem = BaseClass:DefineClass("AudioSystem", BaseSystem)

--- 系统初始化
--- @param backgroundMusicMap table<string, UnityEngine.AudioClip> 背景音乐资源映射表
--- @param sfxMap table<string, UnityEngine.AudioClip> 音效资源映射表
--- @param audioSources table 音频源数组，包含多个UnityEngine.AudioSource对象
function AudioSystem:__init(backgroundMusicMap, sfxMap, audioSources)
    self.backgroundMusicMap = backgroundMusicMap
    self.sfxMap = sfxMap
    self.audioSources = audioSources
    self.backgroundSource = nil
    self.sfxSource = nil

    self:PlayDefaultBGM()
    -- print("[AudioSystem] Init 完成")
    if self.pendingBGMKey then
        local key = self.pendingBGMKey
        local shouldLoop = self.pendingBGMLoop
        self:PlayBGM(key, shouldLoop)
        self.pendingBGMKey = nil
        self.pendingBGMLoop = true
    end
end

--- 系统释放
function AudioSystem:__delete()
    if self.backgroundSource and self.backgroundSource.isPlaying then
        self.backgroundSource:Stop()
    end
    if self.sfxSource and self.sfxSource.isPlaying then
        self.sfxSource:Stop()
    end
end

--- 获取音频剪辑
--- @param isBGM boolean 是否为背景音乐
--- @param clipName string 音频剪辑名称
--- @param channel string 调用通道名称（用于日志记录）
--- @return UnityEngine.AudioClip|nil 音频剪辑对象，找不到则返回nil
function AudioSystem:GetClip(isBGM, clipName, channel)
    if not clipName or clipName == "" then
        -- print(string.format("[AudioSystem] %s -> clipName 为空", channel))
        return nil
    end

    local clip =nil
    if isBGM then
        clip = self.backgroundMusicMap and self.backgroundMusicMap:GetValue(clipName) or nil
    else
        clip = self.sfxMap and self.sfxMap:GetValue(clipName)  or nil
    end
    if not clip then
        -- print(string.format("[AudioSystem] %s -> 找不到音频资源: %s", channel, clipName))
    end
    return clip
end

--- 初始化默认音频源
--- @return boolean 是否成功初始化音频源
function AudioSystem:PlayDefaultBGM()
    if self.backgroundSource and self.sfxSource then
        return true
    end

    -- 初始化背景音乐音频源
    if not self.backgroundSource then
        self.backgroundSource = self.audioSources[0]
        self.backgroundSource.loop = true
        self.backgroundSource.playOnAwake = false
        self.backgroundSource.volume = 1
    end

    -- 初始化音效音频源
    if (not self.sfxSource) and self.audioSources.Length > 1 then
        self.sfxSource = self.audioSources[1]
        self.sfxSource.loop = false
        self.sfxSource.playOnAwake = false
        self.sfxSource.volume = 1
    elseif not self.sfxSource then
        self.sfxSource = self.audioSources[0]
    end

    return self.backgroundSource ~= nil and self.sfxSource ~= nil
end

--- 播放背景音乐
--- @param clipName string 背景音乐名称
--- @param loop boolean|nil 是否循环，默认 true
function AudioSystem:PlayBGM(clipName, loop)
    loop = (loop ~= false) -- 默认循环播放
    self.pendingBGMKey = clipName
    self.pendingBGMLoop = loop

    local clip = self:GetClip(true, clipName, "BGM")
    if not clip then
        return
    end

    self.backgroundSource.loop = loop
    self.backgroundSource.clip = clip
    self.backgroundSource:Play()
end

--- 停止播放背景音乐
function AudioSystem:StopBGM()
    if self.backgroundSource and self.backgroundSource.isPlaying then
        self.backgroundSource:Stop()
    end
end

--- 播放音效（使用 PlayOneShot，支持同时播放多个音效）
--- @param clipName string 音效名称
--- @param volumeScale number|nil 音量缩放，默认 1.0
function AudioSystem:PlaySFX(clipName, volumeScale)
    local clip = self:GetClip(false, clipName, "SFX")
    if not clip then
        return
    end

    -- 使用 PlayOneShot 播放音效，不会覆盖正在播放的音效
    volumeScale = volumeScale or 1.0
    self.sfxSource:PlayOneShot(clip, volumeScale)
    --print(string.format("[AudioSystem] 播放 SFX -> %s (volumeScale:%.2f)", clipName, volumeScale))
end

--- 停止播放音效
function AudioSystem:StopSFX()
    if self.sfxSource and self.sfxSource.isPlaying then
        self.sfxSource:Stop()
    end
end