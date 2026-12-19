--Plaquetta Swampnemic
--Monstruo de Efecto | AGUA | Aqua | Nivel 3 | ATK 1000 / DEF 1000
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Si un monstruo Aqua es Invocado a tu Campo mientras esta carta está en tu mano o Cementerio:
         puedes Invocar esta carta de Modo Especial.
         (Solo puedes usar este efecto de "Plaquetta Swampnemic" una vez por turno.) ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_TRIGGER_O+EFFECT_TYPE_FIELD)
    e1:SetProperty(EFFECT_FLAG_DELAY)
    e1:SetCode(EVENT_SUMMON_SUCCESS)
    e1:SetRange(LOCATION_HAND+LOCATION_GRAVE)
    e1:SetCountLimit(1,{id,0})
    e1:SetCondition(s.spcon)
    e1:SetTarget(s.sptg)
    e1:SetOperation(s.spop)
    c:RegisterEffect(e1)

    local e2=e1:Clone()
    e2:SetCode(EVENT_SPSUMMON_SUCCESS)
    c:RegisterEffect(e2)

    --[[ Efecto 2 (Rápido): puedes Invocar por Fusión 1 Monstruo de Fusión desde tu Deck Extra,
         usando monstruos en tu mano o Campo como Materiales de Fusión. ]]
    local e3=Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id,1))
    e3:SetCategory(CATEGORY_SPECIAL_SUMMON+CATEGORY_FUSION_SUMMON)
    e3:SetType(EFFECT_TYPE_QUICK_O)
    e3:SetCode(EVENT_FREE_CHAIN)
    e3:SetHintTiming(0,TIMINGS_CHECK_MONSTER+TIMING_MAIN_END)
    e3:SetRange(LOCATION_MZONE)
    e3:SetCountLimit(1,{id,1})
    e3:SetTarget(s.fustg)
    e3:SetOperation(s.fusop)
    c:RegisterEffect(e3)
end

-- ============================================
-- EFECTO 1: Invocar Especial desde mano/GY cuando un Aqua es invocado
-- ============================================

-- Condition: en el grupo de invocados hay al menos 1 monstruo Aqua en tu Campo
function s.spcon(e,tp,eg,ep,ev,re,r,rp)
    return eg:IsExists(s.cfilter,1,nil,tp)
end

function s.cfilter(c,tp)
    return c:IsRace(RACE_AQUA) and c:IsControler(tp) and c:IsLocation(LOCATION_MZONE)
end

-- Target
function s.sptg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
           and e:GetHandler():IsCanBeSpecialSummoned(e,0,tp,false,false)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,e:GetHandler(),1,0,0)
end

-- Operation
function s.spop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    if c:IsRelateToEffect(e) then
        Duel.SpecialSummon(c,0,tp,tp,false,false,POS_FACEUP)
    end
end

-- ============================================
-- EFECTO 2: Invocación por Fusión Rápida desde mano o Campo
-- ============================================

-- Filter de materiales: monstruos en mano/campo que puedan ser material de fusión
function s.matfilter(c,e)
    return c:IsCanBeFusionMaterial() and not c:IsImmuneToEffect(e)
end

-- Filter de monstruos de fusión en el Extra Deck
function s.fusfilter(c,e,tp,mg,chkf)
    return c:IsType(TYPE_FUSION) and c:IsCanBeSpecialSummoned(e,SUMMON_TYPE_FUSION,tp,false,false)
        and c:CheckFusionMaterial(mg,nil,chkf)
end

-- Target
function s.fustg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then
        local chkf=tp
        local mg=Duel.GetFusionMaterial(tp):Filter(s.matfilter,nil,e)
        return Duel.IsExistingMatchingCard(s.fusfilter,tp,LOCATION_EXTRA,0,1,nil,e,tp,mg,chkf)
    end
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end

-- Operation
function s.fusop(e,tp,eg,ep,ev,re,r,rp)
    local chkf=tp
    local mg=Duel.GetFusionMaterial(tp):Filter(s.matfilter,nil,e)
    local sg=Duel.GetMatchingGroup(s.fusfilter,tp,LOCATION_EXTRA,0,nil,e,tp,mg,chkf)

    if #sg==0 then return end

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local tc=sg:Select(tp,1,1,nil):GetFirst()
    if not tc then return end

    local mat=Duel.SelectFusionMaterial(tp,tc,mg,nil,chkf)
    if not mat or #mat==0 then return end

    tc:SetMaterial(mat)
    Duel.SendtoGrave(mat,REASON_EFFECT+REASON_MATERIAL+REASON_FUSION)
    Duel.BreakEffect()
    Duel.SpecialSummon(tc,SUMMON_TYPE_FUSION,tp,tp,false,false,POS_FACEUP)
    tc:CompleteProcedure()
end
