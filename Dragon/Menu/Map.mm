#include "Map.h"
#include "MapBase64.h"
#include "Fonts.h"
#include <algorithm>
#include <cmath>

Map::Map()
    : Set(Settings::GetInstance()), dragStartPos(0, 0), windowStartPos(0, 0),
      isDragging(false), windowPos(ImVec2(SCREEN_WIDTH / 8, 30)),
      drawList(nullptr)
{
    InitializeImage(TheIsland, MapTextures[MapType::Island]);
}

Map::~Map()
{
    for (auto &pair : MapTextures)
    {
        if (pair.second)
        {
            CFRelease((CFTypeRef)(pair.second));
            pair.second = 0;
        }
    }
    MapTextures.clear();
}

void Map::RenderToggleWidget(ImVec2 mousePos)
{
    if (!drawList)
        return;

    ImVec2 widgetPos = ImVec2(
        windowPos.x + Set.MapSetting.MapSize - widgetSize - widgetPadding.x,
        windowPos.y + widgetPadding.y
    );

    ImRect widgetRect(widgetPos, ImVec2(widgetPos.x + widgetSize, widgetPos.y + widgetSize));

    bool isHovered = widgetRect.Contains(mousePos);

    if (ImGui::IsMouseReleased(ImGuiMouseButton_Left) && isHovered)
    {
        isVisible = !isVisible;
    }

    drawList->AddRectFilled(widgetRect.Min, widgetRect.Max, IM_COL32(50, 50, 50, 200), 5.0f);

    const char* widgetText = isVisible ? " " ICON_FA_EYE_SLASH : " " ICON_FA_EYE;

    ImVec2 textSize = ImGui::CalcTextSize(widgetText);

    ImVec2 textPos = ImVec2(
        widgetPos.x + (widgetSize - textSize.x) / 2.0f,
        widgetPos.y + (widgetSize - textSize.y) / 2.0f
    );

    drawList->AddText(textPos, Set.MapSetting.MapColor, widgetText);

    if (isHovered)
    {
        drawList->AddRectFilled(widgetRect.Min, widgetRect.Max, IM_COL32(100, 100, 100, 150), 5.0f);
        drawList->AddText(textPos, Set.MapSetting.MapColor, widgetText);
    }
}

void Map::InitFloatingObject(MapType _Map, float xCoord, float yCoord, float rotation)
{
    if (_Map == MapType::Maps || !ImGui::GetCurrentContext())
        return;

    if (_Map != CurrentMap) {
        CurrentMap = _Map;
    }

    drawList = ImGui::GetForegroundDrawList();
    if (!drawList)
        return;

    ImVec2 mousePos = ImGui::GetIO().MousePos;

    if (!isVisible)
    {
        RenderToggleWidget(mousePos);
        return;
    }

    bool mouseDown = ImGui::IsMouseDown(ImGuiMouseButton_Left);
    bool mouseClicked = ImGui::IsMouseClicked(ImGuiMouseButton_Left);
    bool mouseReleased = ImGui::IsMouseReleased(ImGuiMouseButton_Left);

    const float mapSize = std::max(50.0f, Set.MapSetting.MapSize);
    ImRect mapRect(windowPos, ImVec2(windowPos.x + mapSize, windowPos.y + mapSize));

    if (mouseClicked && mapRect.Contains(mousePos))
    {
        isDragging = true;
        dragStartPos = mousePos;
        windowStartPos = windowPos;
    }

    if (isDragging && mouseDown)
    {
        ImVec2 delta = ImVec2(mousePos.x - dragStartPos.x, mousePos.y - dragStartPos.y);
        windowPos = ImVec2(windowStartPos.x + delta.x, windowStartPos.y + delta.y);

        const float maxX = std::max(0.0f, static_cast<float>(SCREEN_WIDTH) - mapSize);
        const float maxY = std::max(0.0f, static_cast<float>(SCREEN_HEIGHT) - mapSize);
        windowPos.x = std::clamp(windowPos.x, 0.0f, maxX);
        windowPos.y = std::clamp(windowPos.y, 0.0f, maxY);
    }

    if (isDragging && mouseReleased)
    {
        isDragging = false;
    }

    ImVec2 mapCenter = ImVec2(windowPos.x + mapSize / 2.0f, windowPos.y + mapSize / 2.0f);

    MapRender(ImVec2(windowPos.x + mapSize, windowPos.y + mapSize), xCoord, yCoord, rotation);

    drawList->AddRect(windowPos, ImVec2(windowPos.x + mapSize, windowPos.y + mapSize), Set.MapSetting.MapColor);

    float fontSize = 15.0f;

    drawList->AddText(ImVec2(mapCenter.x - 3, windowPos.y - fontSize - 2), Set.MapSetting.MapColor, "N");
    drawList->AddText(ImVec2(mapCenter.x - 3, windowPos.y + mapSize + 2), Set.MapSetting.MapColor, "S");
    drawList->AddText(ImVec2(windowPos.x - fontSize - 2, mapCenter.y - 4), Set.MapSetting.MapColor, "W");
    drawList->AddText(ImVec2(windowPos.x + mapSize + 6, mapCenter.y - 4), Set.MapSetting.MapColor, "E");

    RenderToggleWidget(mousePos);
}

void Map::InitializeImage(NSString* MapBase64, ImTextureID& MapTexture)
{
    MapTexture = 0;
    if (!MapBase64 || MapBase64.length == 0)
        return;

    NSData *imageData = [[NSData alloc] initWithBase64EncodedString:MapBase64
                                                            options:NSDataBase64DecodingIgnoreUnknownCharacters];
    if (!imageData)
        return;

    MapImage = [UIImage imageWithData:imageData];

    if (MapImage && MapImage.CGImage)
    {
        id<MTLDevice> device = MTLCreateSystemDefaultDevice();
        if (!device)
            return;

        MTKTextureLoader *textureLoader = [[MTKTextureLoader alloc] initWithDevice:device];
        if (!textureLoader)
            return;

        NSDictionary * const textureLoaderOptions = @{
            MTKTextureLoaderOptionSRGB : @NO,
            MTKTextureLoaderOptionTextureUsage : @(MTLTextureUsageShaderRead),
            MTKTextureLoaderOptionTextureStorageMode : @(MTLStorageModePrivate)
        };

        NSError *error = nil;
        id<MTLTexture> texture = [textureLoader newTextureWithCGImage:MapImage.CGImage
                                                              options:textureLoaderOptions
                                                                error:&error];
        if (texture && !error)
        {
            MapTexture = (ImTextureID)CFBridgingRetain(texture);
        }
    }
}

void Map::ComputeUVs(float centerX, float centerY, float zoom, ImVec2 &uvMin, ImVec2 &uvMax)
{
    const float safeZoom = std::max(1.0f, zoom);
    const float coordSpan = MAX_COORD - MIN_COORD;
    float normalizedCenterX = (coordSpan > 0.0f) ? (centerX - MIN_COORD) / coordSpan : 0.5f;
    float normalizedCenterY = (coordSpan > 0.0f) ? (centerY - MIN_COORD) / coordSpan : 0.5f;

    float halfSize = 0.5f / safeZoom;

    float uMin = normalizedCenterX - halfSize;
    float uMax = normalizedCenterX + halfSize;
    float vMin = normalizedCenterY - halfSize;
    float vMax = normalizedCenterY + halfSize;

    if (uMin < 0.0f) { uMax -= uMin; uMin = 0.0f; }
    if (uMax > 1.0f) { uMin -= (uMax - 1.0f); uMax = 1.0f; }
    if (vMin < 0.0f) { vMax -= vMin; vMin = 0.0f; }
    if (vMax > 1.0f) { vMin -= (vMax - 1.0f); vMax = 1.0f; }

    uMin = std::max(uMin, 0.0f);
    uMax = std::min(uMax, 1.0f);
    vMin = std::max(vMin, 0.0f);
    vMax = std::min(vMax, 1.0f);

    uvMin = ImVec2(uMin, vMin);
    uvMax = ImVec2(uMax, vMax);
}

void Map::MapRender(const ImVec2 &posEnd, float &centerX, float &centerY, float &Yaw)
{
    if (!drawList)
        return;

    auto it = MapTextures.find(CurrentMap);
    if (it == MapTextures.end() || !it->second)
        return;

    ImTextureID ActiveTexture = it->second;

    centerX = fmaxf(MIN_COORD, fminf(MAX_COORD, centerX));
    centerY = fmaxf(MIN_COORD, fminf(MAX_COORD, centerY));

    ImColor finalColor = (Set.MapSetting.bDayTimeMode)
        ? DayNightMode(Set.MapSetting.fDayTime)
        : ImColor(1.0f, 1.0f, 1.0f, Set.MapSetting.MapColor.Value.w);

    ImVec2 uvMin, uvMax;
    ComputeUVs(centerX, centerY, static_cast<float>(Set.MapSetting.MapZoom), uvMin, uvMax);

    drawList->AddImage(
        ActiveTexture,
        windowPos,
        posEnd,
        uvMin,
        uvMax,
        finalColor
    );

    const float uvSpanX = uvMax.x - uvMin.x;
    const float uvSpanY = uvMax.y - uvMin.y;
    if (uvSpanX <= 1e-6f || uvSpanY <= 1e-6f)
        return;

    float normalizedCenterX = (centerX - MIN_COORD) / (MAX_COORD - MIN_COORD);
    float normalizedCenterY = (centerY - MIN_COORD) / (MAX_COORD - MIN_COORD);

    float fracX = (normalizedCenterX - uvMin.x) / uvSpanX;
    float fracY = (normalizedCenterY - uvMin.y) / uvSpanY;

    float mapWidth  = posEnd.x - windowPos.x;
    float mapHeight = posEnd.y - windowPos.y;
    float pointerX = windowPos.x + fracX * mapWidth;
    float pointerY = windowPos.y + fracY * mapHeight;

    DrawTriangle(ImVec2(pointerX, pointerY), Yaw, ImVec4(1.0f, 0.0f, 0.0f, Set.MapSetting.MapColor.Value.w));
}

ImColor Map::DayNightMode(float DayTime)
{
    float normalized;
    if (DayTime <= MID_DAY_TIME) {
        normalized = (DayTime - MIN_DAY_TIME) / (MID_DAY_TIME - MIN_DAY_TIME);
    } else {
        normalized = (MAX_DAY_TIME - DayTime) / (MAX_DAY_TIME - MID_DAY_TIME);
    }

    normalized = std::max(0.0f, std::min(1.0f, normalized));

    ImVec4 nightColor = ImVec4(0.4f, 0.4f, 0.4f, 1.0f);
    ImVec4 dayColor = ImVec4(1.0f, 1.0f, 1.0f, 1.0f);

    ImVec4 currentColor;
    currentColor.x = nightColor.x + (dayColor.x - nightColor.x) * normalized;
    currentColor.y = nightColor.y + (dayColor.y - nightColor.y) * normalized;
    currentColor.z = nightColor.z + (dayColor.z - nightColor.z) * normalized;
    currentColor.w = nightColor.w + (dayColor.w - nightColor.w) * normalized;

    return currentColor;
}

void Map::DrawTriangle(const ImVec2 &position, float angleRadians, const ImVec4 &color)
{
    if (!drawList)
        return;

    float triangleHeight = 6.0f;
    float triangleBase = 3.0f;

    ImVec2 topPoint = ImVec2(position.x, position.y - triangleHeight / 2.0f);
    ImVec2 leftPoint = ImVec2(position.x - triangleBase / 2.0f, position.y + triangleHeight / 2.0f);
    ImVec2 rightPoint = ImVec2(position.x + triangleBase / 2.0f, position.y + triangleHeight / 2.0f);

    auto RotatePoint = [](const ImVec2 &point, float angle, const ImVec2 &center) -> ImVec2 {
        float s = std::sin(angle);
        float c = std::cos(angle);

        return ImVec2(
            c * (point.x - center.x) - s * (point.y - center.y) + center.x,
            s * (point.x - center.x) + c * (point.y - center.y) + center.y
        );
    };

    topPoint = RotatePoint(topPoint, angleRadians, position);
    leftPoint = RotatePoint(leftPoint, angleRadians, position);
    rightPoint = RotatePoint(rightPoint, angleRadians, position);

    drawList->AddTriangleFilled(topPoint, leftPoint, rightPoint, ImColor(color));
}
