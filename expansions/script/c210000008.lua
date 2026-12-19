--Swampnemic Mitosis
--Mágica Rápida
local s,id=GetID()

function s.initial_effect(c)
    --[[ Efecto 1: Selecciona 1 Monstruo de Fusión Aqua que controles;
         Invoca de Modo Especial, desde tu Deck Extra, 1 monstruo con el mismo nombre que ese objetivo,
         pero no puedes Invocar de Modo Especial monstruos con ese nombre por el resto de este turno. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id,0))
    e1:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e1:SetType(EFFECT_TYPE_ACTIVATE)
    e1:SetCode(EVENT_FREE_CHAIN)
    e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e1:SetCountLimit(1,id)
    e1:SetTarget(s.efftg)
    e1:SetOperation(s.effop)
    c:RegisterEffect(e1)

    --[[ Efecto 2 (Rápido): Puedes desterrar esta carta en tu Cementerio,
         y después seleccionar 1 Monstruo de Fusión Aqua en tu Cementerio;
         Invoca de Modo Especial, desde tu Deck Extra, 1 monstruo con el mismo nombre que ese objetivo. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetDescription(aux.Stringid(id,1))
    e2:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e2:SetType(EFFECT_TYPE_QUICK_O)
    e2:SetCode(EVENT_FREE_CHAIN)
    e2:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e2:SetRange(LOCATION_GRAVE)
    e2:SetCountLimit(1,id)
    e2:SetCost(s.gycost)
    e2:SetTarget(s.gytg)
    e2:SetOperation(s.gyop)
    c:RegisterEffect(e2)
end

-- ============================================
-- FILTROS COMPARTIDOS
-- ============================================

-- Filter del Extra Deck: monstruo con el mismo nombre
function s.extranamefilter(c,e,tp,code)
    return c:IsCode(code) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end

-- ============================================
-- EFECTO 1: Desde mano/campo → Invocar copia + restricción de nombre
-- ============================================

-- Filter: Aqua Fusion en tu Campo, y existe copia en Extra Deck
function s.efffilter(c,e,tp)
    return c:IsFaceup() and c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION) and c:IsControler(tp)
        and Duel.IsExistingMatchingCard(s.extranamefilter,tp,LOCATION_EXTRA,0,1,nil,e,tp,c:GetCode())
end

-- Target
function s.efftg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.efffilter(chkc,e,tp) end
    if chk==0 then return Duel.IsExistingTarget(s.efffilter,tp,LOCATION_MZONE,0,1,nil,e,tp) end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
    local g=Duel.SelectTarget(tp,s.efffilter,tp,LOCATION_MZONE,0,1,1,nil,e,tp)
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end

-- Operation
function s.effop(e,tp,eg,ep,ev,re,r,rp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsRelateToEffect(e) then return end
    local code=tc:GetCode()

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local g=Duel.SelectMatchingCard(tp,s.extranamefilter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp,code)
    if #g>0 then
        local sc=g:GetFirst()
        if Duel.SpecialSummon(sc,0,tp,tp,false,false,POS_FACEUP)>0 then
            -- Restricción: no Special Summon monsters con ese nombre
            local e1=Effect.CreateEffect(e:GetHandler())
            e1:SetType(EFFECT_TYPE_FIELD)
            e1:SetCode(EFFECT_CANNOT_SPECIAL_SUMMON)
            e1:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CLIENT_HINT)
            e1:SetDescription(aux.Stringid(id,0))
            e1:SetTargetRange(1,0)
            e1:SetTarget(s.namelimit)
            e1:SetLabel(code)
            e1:SetReset(RESET_PHASE+PHASE_END)
            Duel.RegisterEffect(e1,tp)
        end
    end
end

-- Restricción: no Special Summon monstruos con el código guardado
function s.namelimit(e,c)
    return c:IsCode(e:GetLabel())
end

-- ============================================
-- EFECTO 2: Desde Cementerio → Banish esta carta → Invocar copia
-- ============================================

-- Costo: desterrar esta carta del Cementerio
function s.gycost(e,tp,eg,ep,ev,re,r,rp,chk)
    local c=e:GetHandler()
    if chk==0 then return c:IsAbleToRemoveAsCost() end
    Duel.Remove(c,POS_FACEUP,REASON_COST)
end

-- Filter: Aqua Fusion en tu Cementerio, y existe copia en Extra Deck
function s.gyfilter(c,e,tp)
    return c:IsRace(RACE_AQUA) and c:IsType(TYPE_FUSION) and c:IsLocation(LOCATION_GRAVE) and c:IsControler(tp)
        and c:IsCanBeEffectTarget(e)
        and Duel.IsExistingMatchingCard(s.extranamefilter,tp,LOCATION_EXTRA,0,1,nil,e,tp,c:GetCode())
end

-- Target
function s.gytg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
    if chkc then return chkc:IsLocation(LOCATION_GRAVE) and chkc:IsControler(tp) and s.gyfilter(chkc,e,tp) end
    if chk==0 then
        return Duel.IsExistingTarget(s.gyfilter,tp,LOCATION_GRAVE,0,1,nil,e,tp)
    end
    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_TARGET)
    local g=Duel.SelectTarget(tp,s.gyfilter,tp,LOCATION_GRAVE,0,1,1,nil,e,tp)
    Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,LOCATION_EXTRA)
end

-- Operation
function s.gyop(e,tp,eg,ep,ev,re,r,rp)
    local tc=Duel.GetFirstTarget()
    if not tc or not tc:IsRelateToEffect(e) then return end
    local code=tc:GetCode()

    Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
    local g=Duel.SelectMatchingCard(tp,s.extranamefilter,tp,LOCATION_EXTRA,0,1,1,nil,e,tp,code)
    if #g>0 then
        Duel.SpecialSummon(g:GetFirst(),0,tp,tp,false,false,POS_FACEUP)
    end
end
