---
name: acl-graphics
description: Drawing and pictures with ACL in Delphi or Lazarus code - TACLPaintBox2D and the TACL2DRender (Direct2D, GDI+, Cairo), TACLTimer animation, TACLImageList, TACLImageBox, TACLSubImageSelector (crop frame), TACLMagnifierGlass, progress bar and activity indicator, and skinning controls through TACLResourceCollection and Style properties. Use when a window needs custom drawing, an animated view, image display or cropping, or custom colours on TACL* controls. Read acl-basics first.
---

# ACL graphics

Working code: `Demo/Demo.Page.Graphics.pas`; skin resources in `Demo/Demo.Page.Settings.pas` (`BuildSkin`).

## Custom drawing: TACLPaintBox2D

Units: `ACL.UI.Controls.Scene2D`, `ACL.Graphics.Ex`.

```pascal
FScene := TACLPaintBox2D.Create(Self);
FScene.OnPaint := HandlerPaint;
if TACLRenderMode.Direct2D.IsAvailable then
  FScene.RenderMode := TACLRenderMode.Direct2D;   // Default is GDI+ on Windows

procedure TPage.HandlerPaint(Sender: TObject; Render: TACL2DRender);
begin
  Render.FillRectangleByGradient(FScene.ClientRect, $FF101820, $FF1E2A38, True);
  Render.FillRectangle(Rect(10, 10, 40, 90), $D0FF8000);
  Render.DrawCurve($FFFFFFFF, Points, 0.5, 2);          // array of TPoint, tension, width
  Render.DrawText('Hello', TextRect, $FFE0E0E0, Font);  // a TFont you own
end;
```

- Colours are ARGB `TAlphaColor` values: `$AARRGGBB`. A `TColor` is BGR with no alpha: convert it yourself.
- `Render.FriendlyName` names the backend in use. `RenderMode.NextAvailable` cycles through backends but also returns `Default`, which is only an alias: skip it.
- The paint box has no default size: give it a height or an alignment.
- Pick colours from `TACLApplication.IsDarkMode`, and redraw when the theme changes.

## Animation: TACLTimer

Unit `ACL.Timers`. `HighResolution := True` allows intervals below about 15 ms. In the demo an interval of 16 gave about 32 to 36 ticks a second, not 60 (cause not investigated): compute the animation from elapsed time, not from the tick count. In the handler call `Invalidate` on the paint box, and only while it is `Showing`. Create the timer with a `nil` owner and free it first in the destructor, before the controls it touches.

## Status indicators

- `TACLProgressBar`: `Max`, `Progress` (a floating-point value).
- `TACLActivityIndicator`: `Caption`, `Active := True` while work of unknown length runs.
- `TACLBevel`: a separator line; give it a height.

## Images

- `TACLImageList` (`ACL.UI.ImageList`): `SetSize(W, H)`, `SourceDPI := 96`, `Scalable := True`, `AddBitmap(Bitmap)`, `ReplaceBitmap(Index, Bitmap)`. A 32-bit `TBitmap` painted with GDI has a zero alpha channel and shows nothing: draw into a `pf24bit` bitmap, or fill the alpha yourself.
- `TACLImageBox` (`ACL.UI.Controls.Images`) shows a glyph or an image-list entry, not a `TBitmap` directly:
  ```pascal
  FBox.PictureClass := TACLImagePictureImageList;
  LPicture := FBox.Picture as TACLImagePictureImageList;
  LPicture.Images := FImages;
  LPicture.ImageIndex := 0;
  ```
- `TACLSubImageSelector`: a movable, resizable frame over a picture, for cropping. Set `ImageSize` (the picture's size) and `ImageCrop` (a rectangle in picture coordinates). The control does not hold the picture: draw it in `OnPaint(Sender; Canvas: TCanvas; const ImageRect: TRect)`, for example `Canvas.StretchDraw(ImageRect, Bitmap)`. `OnChanged` fires when the frame moves.
- `TACLMagnifierGlass`: live zoom of the screen under the cursor. `Zoom := 6`, `ShowGridLines := True`, `OnUpdate`, `ColorAtPoint` (a `TColor`).

## Skins: resources and styles

Every control has a `Style` object whose colours, fonts and textures are resources, and a `ResourceCollection` property. A `TACLResourceCollection` (`ACL.UI.Resources`) holds named resources; a style picks one by its ID.

```pascal
FSkin := TACLResourceCollection.Create(Self);
FAccent := FSkin.Items.AddColor('App.Accent', clRed);   // returns a TACLResourceColor

Label1.ResourceCollection := FSkin;
Label1.Style.ColorText.ID := 'App.Accent';

FAccent.Value := TAlphaColor($FF3D8BCD);   // every control using the ID is repainted
```

To find what a style offers, run `api-digest.ps1` on the style class (for a label: `TACLStyleLabel` has `ColorText`, `ColorTextDisabled`, `ColorTextHyperlink`, `ColorLine1`...). The collection also has `AddMargins`, `AddTexture`, `LoadFromFile` and `SaveToFile`, and a `MasterCollection` to layer a custom skin over a base one. The dark and light themes need no collection: `TACLApplication.DarkMode` switches the built-in resources.
