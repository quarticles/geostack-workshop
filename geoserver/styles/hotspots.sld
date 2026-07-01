<?xml version="1.0" encoding="UTF-8"?>
<!--
  hotspots.sld — Ranked liveability hotspots (heatmap style)
  Three rules match on the score column (1 / 2 / 3) and apply a
  yellow → green colour ramp, reading like a heatmap.
  Thin strokes are suppressed so zone boundaries don't dominate.
-->
<StyledLayerDescriptor version="1.0.0"
  xmlns="http://www.opengis.net/sld"
  xmlns:ogc="http://www.opengis.net/ogc"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xsi:schemaLocation="http://www.opengis.net/sld
    http://schemas.opengis.net/sld/1.0.0/StyledLayerDescriptor.xsd">

  <NamedLayer>
    <Name>liveability_hotspots</Name>
    <UserStyle>
      <Title>Liveability Hotspots</Title>

      <FeatureTypeStyle>

        <!-- Score 1 — Fair: ≤600m park + ≤750m service -->
        <Rule>
          <Title>Fair (≤600m park, ≤750m service)</Title>
          <ogc:Filter>
            <ogc:PropertyIsEqualTo>
              <ogc:PropertyName>score</ogc:PropertyName>
              <ogc:Literal>1</ogc:Literal>
            </ogc:PropertyIsEqualTo>
          </ogc:Filter>
          <PolygonSymbolizer>
            <Fill>
              <CssParameter name="fill">#fedf5a</CssParameter>
              <CssParameter name="fill-opacity">0.50</CssParameter>
            </Fill>
            <Stroke>
              <CssParameter name="stroke">#fedf5a</CssParameter>
              <CssParameter name="stroke-width">0.3</CssParameter>
            </Stroke>
          </PolygonSymbolizer>
        </Rule>

        <!-- Score 2 — Good: ≤400m park + ≤500m service -->
        <Rule>
          <Title>Good (≤400m park, ≤500m service)</Title>
          <ogc:Filter>
            <ogc:PropertyIsEqualTo>
              <ogc:PropertyName>score</ogc:PropertyName>
              <ogc:Literal>2</ogc:Literal>
            </ogc:PropertyIsEqualTo>
          </ogc:Filter>
          <PolygonSymbolizer>
            <Fill>
              <CssParameter name="fill">#78c679</CssParameter>
              <CssParameter name="fill-opacity">0.60</CssParameter>
            </Fill>
            <Stroke>
              <CssParameter name="stroke">#78c679</CssParameter>
              <CssParameter name="stroke-width">0.3</CssParameter>
            </Stroke>
          </PolygonSymbolizer>
        </Rule>

        <!-- Score 3 — Excellent: ≤200m park + ≤250m service -->
        <Rule>
          <Title>Excellent (≤200m park, ≤250m service)</Title>
          <ogc:Filter>
            <ogc:PropertyIsEqualTo>
              <ogc:PropertyName>score</ogc:PropertyName>
              <ogc:Literal>3</ogc:Literal>
            </ogc:PropertyIsEqualTo>
          </ogc:Filter>
          <PolygonSymbolizer>
            <Fill>
              <CssParameter name="fill">#238b45</CssParameter>
              <CssParameter name="fill-opacity">0.70</CssParameter>
            </Fill>
            <Stroke>
              <CssParameter name="stroke">#238b45</CssParameter>
              <CssParameter name="stroke-width">0.3</CssParameter>
            </Stroke>
          </PolygonSymbolizer>
        </Rule>

      </FeatureTypeStyle>
    </UserStyle>
  </NamedLayer>
</StyledLayerDescriptor>
