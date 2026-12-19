--Swampnemic Morass Personificated
--Monstruo de Fusión de Efecto | AGUA | Aqua | Nivel 9 | ATK 3000 | DEF 3000
--1 Monstruo de Fusión "Swampnemic" + 2 Monstruos Aqua de Nivel 3
local s,id=GetID()

function s.initial_effect(c)
    --Fusion Summon
    c:EnableReviveLimit()
    Fusion.AddProcMix(c,true,false,
        s.matfilter1,
        s.matfilter2,
        s.matfilter2)

    --[[ Efecto 1: Esta carta gana 200 ATK por cada monstruo "Swampnemic"
         en tu Campo y/o Cementerio. ]]
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_UPDATE_ATTACK)
    e1:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
    e1:SetRange(LOCATION_MZONE)
    e1:SetValue(s.atkval)
    c:RegisterEffect(e1)

    --[[ Efecto 2: Esta carta puede realizar 1 ataque adicional durante cada Battle Phase
         por cada carta equipada a monstruos Aqua que controles. ]]
    local e2=Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_SINGLE)
    e2:SetCode(EFFECT_EXTRA_ATTACK)
    e2:SetProperty(EFFECT_FLAG_SINGLE_RANGE)
    e2:SetRange(LOCATION_MZONE)
    e2:SetValue(s.extraatk)
    c:RegisterEffect(e2)

    --[[ Efecto 3 (Rápido): Si tu oponente activa un efecto de carta desde su Cementerio:
         niega la activación, y después equípale esa carta a esta carta.
         (Solo puedes usar este efecto de "Swampnemic Morass Personificated" una vez por turno.) ]]
    local e3=Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id,0))
    e3:SetCategory(CATEGORY_NEGATE+CATEGORY_EQUIP)
    e3:SetType(EFFECT_TYPE_QUICK_O)
    e3:SetCode(EVENT_CHAINING)
    e3:SetRange(LOCATION_MZONE)
    e3:SetCountLimit(1,{id,0})
    e3:SetCondition(s.negcon)
    e3:SetTarget(s.negtg)
    e3:SetOperation(s.negop)
    c:RegisterEffect(e3)
end

-- Material 1: Monstruo de Fusión "Swampnemic"
function s.matfilter1(c,fc,sumtype,tp)
    return c:IsSetCard(0x1389,fc,sumtype,tp) and c:IsType(TYPE_FUSION,fc,sumtype,tp) and c:IsRace(RACE_AQUA,fc,sumtype,tp)
end

-- Material 2 y 3: Monstruos Aqua de Nivel 3
function s.matfilter2(c,fc,sumtype,tp)
    return c:IsRace(RACE_AQUA,fc,sumtype,tp) and c:IsLevel(3)
end

-- ============================================
-- EFECTO 1: Ganar 200 ATK por cada Swampnemic en Campo/GY
-- ============================================
function s.swampfilter(c)
    return c:IsSetCard(0x1389) and c:IsType(TYPE_MONSTER)
end

function s.atkval(e,c)
    local tp=e:GetHandlerPlayer()
    return Duel.GetMatchingGroupCount(s.swampfilter,tp,LOCATION_MZONE+LOCATION_GRAVE,0,nil)*200
end

-- ============================================
-- EFECTO 2: Ataques extra por equipos en Aqua
-- ============================================
function s.aquafilter(c)
    return c:IsFaceup() and c:IsRace(RACE_AQUA)
end

function s.extraatk(e,c)
    local tp=e:GetHandlerPlayer()
    local g=Duel.GetMatchingGroup(s.aquafilter,tp,LOCATION_MZONE,0,nil)
    local eqcount=0
    for tc in aux.Next(g) do
        eqcount=eqcount+tc:GetEquipCount()
    end
    return eqcount
end

-- ============================================
-- EFECTO 3: Negar efecto desde GY del oponente y equipar la carta
-- ============================================
function s.negcon(e,tp,eg,ep,ev,re,r,rp)
    return rp==1-tp and re:GetHandler():IsLocation(LOCATION_GRAVE)
end

function s.negtg(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SetOperationInfo(0,CATEGORY_NEGATE,eg,1,0,0)
    if re:GetHandler():IsRelateToEffect(re) then
        Duel.SetOperationInfo(0,CATEGORY_EQUIP,re:GetHandler(),1,0,0)
    end
end

function s.negop(e,tp,eg,ep,ev,re,r,rp)
    local c=e:GetHandler()
    local rc=re:GetHandler()

    if Duel.NegateActivation(ev) and rc:IsRelateToEffect(re) and c:IsRelateToEffect(e) and c:IsFaceup() then
        Duel.Equip(tp,rc,c,true)
        local e1=Effect.CreateEffect(c)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_EQUIP_LIMIT)
        e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
        e1:SetValue(s.eqlimit)
        e1:SetReset(RESET_EVENT+RESETS_STANDARD)
        rc:RegisterEffect(e1)
    end
end

function s.eqlimit(e,c)
    return e:GetOwner()==c
end
