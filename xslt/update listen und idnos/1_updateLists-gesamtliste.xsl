<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:tei="http://www.tei-c.org/ns/1.0" xmlns:xs="http://www.w3.org/2001/XMLSchema"
 exclude-result-prefixes="#all"
    version="3.0">
    <!-- Wird vom Workflow .github/workflows/update-lists-from-pmb.yml auf listperson.xml und
         listwork.xml angewandt; danach folgt 2_namespace-fix.xsl.

         Macht dasselbe wie 1_updateLists.xsl, holt die Einträge aber nicht einzeln über die
         API der PMB, sondern aus deren Gesamtliste (media/listperson.xml bzw. listbibl.xml).
         Findet sich ein Eintrag dort nicht, bleibt der bisherige unverändert stehen. -->
    <xsl:mode on-no-match="shallow-copy"/>
    <xsl:mode name="pmb" on-no-match="shallow-copy"/>
    <xsl:output method="xml" indent="yes"/>

    <!-- URI der heruntergeladenen Gesamtliste -->
    <xsl:param name="pmb-liste" as="xs:string" required="yes"/>
    <xsl:variable name="pmb" select="doc($pmb-liste)"/>

    <xsl:key name="nach-nummer" match="tei:listPerson/tei:person | tei:listBibl/tei:bibl[@xml:id]"
        use="substring-after(@xml:id, '__')"/>
    <!-- Nach einer Zusammenführung in der PMB behält der verbleibende Eintrag die
         alte Nummer als zusätzliche idno -->
    <xsl:key name="nach-idno" match="tei:listPerson/tei:person | tei:listBibl/tei:bibl[@xml:id]"
        use="tei:idno[@subtype = 'pmb'] ! replace(., '^.*/entity/(\d+)/?\s*$', '$1')"/>

    <xsl:function name="tei:pmb-eintrag" as="element()?">
        <xsl:param name="eintrag" as="element()"/>
        <xsl:variable name="nummer" select="substring-after($eintrag/@xml:id, 'pmb')"/>
        <xsl:sequence
            select="(key('nach-nummer', $nummer, $pmb), key('nach-idno', $nummer, $pmb))[1]"/>
    </xsl:function>

    <xsl:template
        match="tei:listPerson/tei:person[starts-with(@xml:id, 'pmb')] | tei:listBibl/tei:bibl[starts-with(@xml:id, 'pmb')]">
        <xsl:variable name="neu" select="tei:pmb-eintrag(.)"/>
        <xsl:variable name="neue-id" select="'pmb' || substring-after($neu/@xml:id, '__')"/>
        <xsl:choose>
            <xsl:when test="empty($neu)">
                <xsl:message select="'::warning::' || @xml:id || ' fehlt in der PMB, bisheriger Eintrag bleibt stehen'"/>
                <xsl:copy-of select="."/>
            </xsl:when>
            <xsl:when test="$neue-id != @xml:id and (../*/@xml:id = $neue-id or preceding-sibling::*[starts-with(@xml:id, 'pmb')][tei:pmb-eintrag(.) is $neu])">
                <xsl:message select="'::warning::' || @xml:id || ' wurde in der PMB mit ' || $neue-id || ' zusammengeführt, das schon in der Liste steht; Eintrag entfernt'"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:if test="$neue-id != @xml:id">
                    <xsl:message select="'::warning::' || @xml:id || ' heißt nach Zusammenführung in der PMB nun ' || $neue-id"/>
                </xsl:if>
                <xsl:element name="{local-name($neu)}" namespace="http://www.tei-c.org/ns/1.0">
                    <xsl:apply-templates select="$neu/@*, $neu/node()" mode="pmb"/>
                    <!-- von add_mentions.py erzeugte Erwähnungen behalten -->
                    <xsl:copy-of select="tei:note[@type = 'mentions']" copy-namespaces="no"/>
                </xsl:element>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <!-- Leerraum zwischen Elementen weglassen, damit neu eingerückt wird -->
    <xsl:template match="text()[not(normalize-space())][../*]" mode="pmb"/>
</xsl:stylesheet>
